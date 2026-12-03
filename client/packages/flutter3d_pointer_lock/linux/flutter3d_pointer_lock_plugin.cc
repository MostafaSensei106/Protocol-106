// Locks the pointer to the window and reports its motion as relative deltas.
//
// X11 has no relative-pointer call of its own either, so this does what games
// have long done there: the seat is grabbed with a blank cursor, the pointer
// is warped to the window's centre, and each motion is reported as how far it
// got from there before being warped back. The warp's own motion lands exactly
// on the centre and is skipped.
//
// Wayland forbids warping, so the same warp trick cannot work: the cursor
// reaches the window edge and stops. Instead this binds `zwp_relative_pointer_v1`
// for the seat's pointer, which streams unclipped motion straight from the
// compositor. The seat grab still hides the cursor and keeps it over the view;
// the relative pointer supplies the delta independently of where the cursor is.
//
// As on macOS, this object outlives a Dart hot restart, which is why `reset`
// can let go of a pointer the restarted Dart no longer knows it holds.
#include "include/flutter3d_pointer_lock/flutter3d_pointer_lock_plugin.h"

#include <gdk/gdkwayland.h>
#include <gtk/gtk.h>
#include <string.h>
#include <wayland-client.h>

#include "protocol/relative-pointer-unstable-v1-client-protocol.h"

#define FLUTTER3D_POINTER_LOCK_PLUGIN(obj)                                     \
  (G_TYPE_CHECK_INSTANCE_CAST((obj), flutter3d_pointer_lock_plugin_get_type(), \
                              Flutter3dPointerLockPlugin))

namespace {

// State codes shared with the Dart side, as on macOS.
constexpr int kStateReleased = 0;
constexpr int kStateCaptured = 1;

}  // namespace

struct _PointerLockPlugin {
  GObject parent_instance;
  FlMethodChannel* methods;
  FlEventChannel* events;
  GtkWidget* view;
  gboolean listening;
  gboolean captured;
  gboolean wayland;
  GdkSeat* seat;
  gint centre_x;
  gint centre_y;
  struct wl_display* wl_display;
  struct wl_registry* wl_registry;
  struct zwp_relative_pointer_manager_v1* relative_manager;
  struct zwp_relative_pointer_v1* relative_pointer;
  gdouble last_x;
  gdouble last_y;
  gboolean have_last;
};

G_DEFINE_TYPE(Flutter3dPointerLockPlugin, flutter3d_pointer_lock_plugin, g_object_get_type())

static void send_state(Flutter3dPointerLockPlugin* self, int state) {
  if (!self->listening) return;
  g_autoptr(FlValue) value = fl_value_new_int(state);
  fl_event_channel_send(self->events, value, nullptr, nullptr);
}

static void send_motion(Flutter3dPointerLockPlugin* self, double dx,
                        double dy) {
  if (!self->listening) return;
  const double values[2] = {dx, dy};
  g_autoptr(FlValue) list = fl_value_new_float_list(values, 2);
  fl_event_channel_send(self->events, list, nullptr, nullptr);
}

// --- Wayland relative pointer -------------------------------------------

static void relative_motion_cb(void* data, struct zwp_relative_pointer_v1*,
                               uint32_t, uint32_t, wl_fixed_t dx,
                               wl_fixed_t dy, wl_fixed_t dx_unaccel,
                               wl_fixed_t dy_unaccel) {
  Flutter3dPointerLockPlugin* self = FLUTTER3D_POINTER_LOCK_PLUGIN(data);
  if (!self->captured) return;
  // Raw, pre-acceleration motion: the desktop's pointer speed curve should not
  // colour an aim that is already scaled by the in-game sensitivity.
  send_motion(self, wl_fixed_to_double(dx_unaccel),
              wl_fixed_to_double(dy_unaccel));
}

static const struct zwp_relative_pointer_v1_listener relative_pointer_listener = {
    relative_motion_cb};

static void registry_global_cb(void* data, struct wl_registry* registry,
                               uint32_t name, const char* interface,
                               uint32_t) {
  Flutter3dPointerLockPlugin* self = FLUTTER3D_POINTER_LOCK_PLUGIN(data);
  if (strcmp(interface, zwp_relative_pointer_manager_v1_interface.name) == 0) {
    self->relative_manager = static_cast<zwp_relative_pointer_manager_v1*>(
        wl_registry_bind(registry, name,
                         &zwp_relative_pointer_manager_v1_interface, 1));
  }
}

static void registry_global_remove_cb(void*, struct wl_registry*, uint32_t) {}

static const struct wl_registry_listener registry_listener = {
    registry_global_cb, registry_global_remove_cb};

// Binds the compositor's relative-pointer factory once, on the display GTK
// already owns. Events are dispatched by GTK's own Wayland event source, so no
// extra loop or thread is needed.
static void wayland_init(Flutter3dPointerLockPlugin* self, GdkDisplay* display) {
  if (self->wayland || !GDK_IS_WAYLAND_DISPLAY(display)) return;
  self->wl_display = gdk_wayland_display_get_wl_display(display);
  if (self->wl_display == nullptr) return;
  self->wayland = TRUE;
  self->wl_registry = wl_display_get_registry(self->wl_display);
  wl_registry_add_listener(self->wl_registry, &registry_listener, self);
  wl_display_roundtrip(self->wl_display);
}

static void wayland_attach_pointer(Flutter3dPointerLockPlugin* self) {
  if (!self->wayland || self->relative_pointer != nullptr ||
      self->relative_manager == nullptr || self->seat == nullptr) {
    return;
  }
  GdkDevice* pointer = gdk_seat_get_pointer(self->seat);
  if (pointer == nullptr) return;
  struct wl_pointer* wl_pointer = gdk_wayland_device_get_wl_pointer(pointer);
  if (wl_pointer == nullptr) return;
  self->relative_pointer =
      zwp_relative_pointer_manager_v1_get_relative_pointer(
          self->relative_manager, wl_pointer);
  zwp_relative_pointer_v1_add_listener(self->relative_pointer,
                                       &relative_pointer_listener, self);
}

static void wayland_detach_pointer(Flutter3dPointerLockPlugin* self) {
  if (self->relative_pointer != nullptr) {
    zwp_relative_pointer_v1_destroy(self->relative_pointer);
    self->relative_pointer = nullptr;
  }
}

// --- Capture -------------------------------------------------------------

// The view's centre on the screen, and the pointer put there. X11 only.
static void centre(Flutter3dPointerLockPlugin* self) {
  GdkWindow* window = gtk_widget_get_window(self->view);
  if (window == nullptr || self->seat == nullptr) return;
  gint x, y;
  gdk_window_get_origin(window, &x, &y);
  self->centre_x = x + gtk_widget_get_allocated_width(self->view) / 2;
  self->centre_y = y + gtk_widget_get_allocated_height(self->view) / 2;
  GdkDevice* pointer = gdk_seat_get_pointer(self->seat);
  gdk_device_warp(pointer, gtk_widget_get_screen(self->view), self->centre_x,
                  self->centre_y);
}

static void capture(Flutter3dPointerLockPlugin* self) {
  if (self->captured || self->view == nullptr) return;
  GdkWindow* window = gtk_widget_get_window(self->view);
  if (window == nullptr) return;
  GdkDisplay* display = gdk_window_get_display(window);
  wayland_init(self, display);
  GdkSeat* seat = gdk_display_get_default_seat(display);
  g_autoptr(GdkCursor) blank =
      gdk_cursor_new_for_display(display, GDK_BLANK_CURSOR);
  const GdkGrabStatus status =
      gdk_seat_grab(seat, window, GDK_SEAT_CAPABILITY_ALL_POINTING, TRUE,
                    blank, nullptr, nullptr, nullptr);
  if (status != GDK_GRAB_SUCCESS) return;
  self->seat = seat;
  self->captured = TRUE;
  self->have_last = FALSE;
  if (self->wayland) {
    wayland_attach_pointer(self);
  } else {
    centre(self);
  }
  send_state(self, kStateCaptured);
}

// `notify`: whether Dart is told — false when Dart asked and knows.
static void release(Flutter3dPointerLockPlugin* self, gboolean notify) {
  wayland_detach_pointer(self);
  if (self->seat != nullptr) gdk_seat_ungrab(self->seat);
  self->seat = nullptr;
  const gboolean was = self->captured;
  self->captured = FALSE;
  self->have_last = FALSE;
  if (notify && was) send_state(self, kStateReleased);
}

static gboolean motion_cb(GtkWidget*, GdkEventMotion* event,
                          gpointer user_data) {
  Flutter3dPointerLockPlugin* self = FLUTTER3D_POINTER_LOCK_PLUGIN(user_data);
  if (!self->captured) return FALSE;
  // Wayland deltas come from the relative pointer; the absolute event here
  // would only ever report clipping at the window edge.
  if (self->wayland) {
    // No relative-pointer protocol: fall back to the change between absolute
    // positions, clamped, so an edge-clipped cursor cannot spin the camera.
    if (self->relative_pointer == nullptr) {
      const gdouble x = event->x_root;
      const gdouble y = event->y_root;
      if (self->have_last) {
        send_motion(self, CLAMP(x - self->last_x, -100.0, 100.0),
                    CLAMP(y - self->last_y, -100.0, 100.0));
      }
      self->last_x = x;
      self->last_y = y;
      self->have_last = TRUE;
    }
    return TRUE;
  }
  const gint x = static_cast<gint>(event->x_root);
  const gint y = static_cast<gint>(event->y_root);
  // The warp arriving, not the player moving.
  if (x == self->centre_x && y == self->centre_y) return TRUE;
  send_motion(self, event->x_root - self->centre_x,
              event->y_root - self->centre_y);
  centre(self);
  // Flutter is not told the cursor moved: it is hidden, and a hover that
  // jumps to the centre every event is nothing a widget should act on.
  return TRUE;
}

static gboolean focus_out_cb(GtkWidget*, GdkEvent*, gpointer user_data) {
  // Release rather than pause: a hidden, grabbed pointer over another
  // application is one the player cannot get back.
  release(FLUTTER3D_POINTER_LOCK_PLUGIN(user_data), TRUE);
  return FALSE;
}

static void method_cb(FlMethodChannel*, FlMethodCall* call,
                      gpointer user_data) {
  Flutter3dPointerLockPlugin* self = FLUTTER3D_POINTER_LOCK_PLUGIN(user_data);
  const gchar* method = fl_method_call_get_name(call);
  g_autoptr(FlMethodResponse) response = nullptr;
  if (g_strcmp0(method, "capture") == 0) {
    capture(self);
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(nullptr));
  } else if (g_strcmp0(method, "release") == 0 ||
             g_strcmp0(method, "reset") == 0) {
    // `reset` is Dart's first call, and does something only after a hot
    // restart left the pointer captured.
    release(self, FALSE);
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(nullptr));
  } else if (g_strcmp0(method, "isCaptured") == 0) {
    g_autoptr(FlValue) value = fl_value_new_bool(self->captured);
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(value));
  } else {
    response = FL_METHOD_RESPONSE(fl_method_not_implemented_response_new());
  }
  fl_method_call_respond(call, response, nullptr);
}

static FlMethodErrorResponse* listen_cb(FlEventChannel*, FlValue*,
                                        gpointer user_data) {
  auto* self = FLUTTER3D_POINTER_LOCK_PLUGIN(user_data);
  self->listening = TRUE;
  send_state(self, self->captured ? kStateCaptured : kStateReleased);
  return nullptr;
}

static FlMethodErrorResponse* cancel_cb(FlEventChannel*, FlValue*,
                                        gpointer user_data) {
  Flutter3dPointerLockPlugin* self = FLUTTER3D_POINTER_LOCK_PLUGIN(user_data);
  // Losing the stream means Dart is gone or reloading; holding the pointer
  // past that strands the cursor.
  release(self, FALSE);
  self->listening = FALSE;
  return nullptr;
}

static void flutter3d_pointer_lock_plugin_dispose(GObject* object) {
  Flutter3dPointerLockPlugin* self = FLUTTER3D_POINTER_LOCK_PLUGIN(object);
  release(self, FALSE);
  if (self->wl_registry != nullptr) {
    wl_registry_destroy(self->wl_registry);
    self->wl_registry = nullptr;
  }
  if (self->relative_manager != nullptr) {
    zwp_relative_pointer_manager_v1_destroy(self->relative_manager);
    self->relative_manager = nullptr;
  }
  g_clear_object(&self->methods);
  g_clear_object(&self->events);
  G_OBJECT_CLASS(flutter3d_pointer_lock_plugin_parent_class)->dispose(object);
}

static void flutter3d_pointer_lock_plugin_class_init(Flutter3dPointerLockPluginClass* klass) {
  G_OBJECT_CLASS(klass)->dispose = flutter3d_pointer_lock_plugin_dispose;
}

static void flutter3d_pointer_lock_plugin_init(Flutter3dPointerLockPlugin*) {}

// FlView's child event box consumes motion before it reaches FlView itself.
// The generic event signal runs before Flutter's motion-notify-event handler.
static gboolean event_cb(GtkWidget* widget, GdkEvent* event, gpointer data) {
  if (event->type != GDK_MOTION_NOTIFY) return FALSE;
  return motion_cb(widget, &event->motion, data);
}

static GtkWidget* find_event_widget(GtkWidget* widget) {
  if (GTK_IS_EVENT_BOX(widget)) return widget;
  if (!GTK_IS_CONTAINER(widget)) return nullptr;
  GList* children = gtk_container_get_children(GTK_CONTAINER(widget));
  GtkWidget* found = nullptr;
  for (GList* item = children; item != nullptr && found == nullptr;
       item = item->next) {
    found = find_event_widget(GTK_WIDGET(item->data));
  }
  g_list_free(children);
  return found;
}

void flutter3d_pointer_lock_plugin_register_with_registrar(FlPluginRegistrar* registrar) {
  Flutter3dPointerLockPlugin* plugin = FLUTTER3D_POINTER_LOCK_PLUGIN(
      g_object_new(flutter3d_pointer_lock_plugin_get_type(), nullptr));

  FlBinaryMessenger* messenger = fl_plugin_registrar_get_messenger(registrar);
  g_autoptr(FlStandardMethodCodec) codec = fl_standard_method_codec_new();
  plugin->methods = fl_method_channel_new(
      messenger, "dev.flutter3d/flutter3d_pointer_lock", FL_METHOD_CODEC(codec));
  fl_method_channel_set_method_call_handler(
      plugin->methods, method_cb, g_object_ref(plugin), g_object_unref);
  plugin->events = fl_event_channel_new(
      messenger, "dev.flutter3d/flutter3d_pointer_lock/events", FL_METHOD_CODEC(codec));
  fl_event_channel_set_stream_handlers(plugin->events, listen_cb, cancel_cb,
                                       g_object_ref(plugin), g_object_unref);

  FlView* view = fl_plugin_registrar_get_view(registrar);
  if (view != nullptr) {
    plugin->view = find_event_widget(GTK_WIDGET(view));
    if (plugin->view == nullptr) plugin->view = GTK_WIDGET(view);
    gtk_widget_add_events(plugin->view, GDK_POINTER_MOTION_MASK);
    g_signal_connect_object(plugin->view, "event",
                            G_CALLBACK(event_cb), plugin, G_CONNECT_DEFAULT);
    GtkWidget* window = gtk_widget_get_toplevel(plugin->view);
    g_signal_connect(window, "focus-out-event", G_CALLBACK(focus_out_cb),
                     plugin);
  }

  g_object_unref(plugin);
}
