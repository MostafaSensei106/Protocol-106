#include "gpu_preferences.h"

#include <cstring>
#include <cerrno>
#include <string>
#include <sys/stat.h>
#include <unistd.h>

namespace {
std::string startup = "auto";
std::string warning;
char** original_environment = nullptr;
char** restart_arguments = nullptr;

gchar* config_path() {
  return g_build_filename(g_get_user_config_dir(), "protocol106", "graphics.ini", nullptr);
}

std::string saved_selection() {
  g_autofree gchar* path = config_path();
  g_autoptr(GKeyFile) config = g_key_file_new();
  if (!g_key_file_load_from_file(config, path, G_KEY_FILE_NONE, nullptr)) return "auto";
  g_autofree gchar* value = g_key_file_get_string(config, "graphics", "adapter", nullptr);
  return value ? value : "auto";
}

std::string device_driver(const std::string& id) {
  g_autofree gchar* path = g_build_filename("/sys/bus/pci/devices", id.c_str(), "driver", nullptr);
  g_autofree gchar* link = g_file_read_link(path, nullptr);
  if (!link) return "";
  g_autofree gchar* name = g_path_get_basename(link);
  return name;
}

bool validate(const std::string& id) {
  if (id == "auto") return true;
  if (!g_regex_match_simple("^[0-9a-f]{4}:[0-9a-f]{2}:[0-9a-f]{2}\\.[0-7]$",
                            id.c_str(), G_REGEX_DEFAULT, G_REGEX_MATCH_DEFAULT)) return false;
  const auto driver = device_driver(id);
  if (driver != "nvidia" && driver != "amdgpu" && driver != "i915" &&
      driver != "xe" && driver != "nouveau") return false;
  g_autofree gchar* path = g_build_filename("/sys/bus/pci/devices", id.c_str(), "class", nullptr);
  g_autofree gchar* contents = nullptr;
  if (!g_file_get_contents(path, &contents, nullptr, nullptr) ||
      !g_str_has_prefix(contents, "0x03")) return false;
  // PRIME's default NVIDIA provider is unambiguous only on single-NVIDIA systems.
  if (driver == "nvidia") {
    int count = 0;
    g_autoptr(GDir) dir = g_dir_open("/sys/bus/pci/devices", 0, nullptr);
    if (!dir) return false;
    while (const gchar* candidate = g_dir_read_name(dir)) {
      if (device_driver(candidate) != "nvidia") continue;
      g_autofree gchar* cls = g_build_filename("/sys/bus/pci/devices", candidate, "class", nullptr);
      g_autofree gchar* value = nullptr;
      if (g_file_get_contents(cls, &value, nullptr, nullptr) && g_str_has_prefix(value, "0x03")) count++;
    }
    if (count != 1) return false;
  }
  return true;
}

void respond_error(FlMethodCall* call, const char* code, const char* message) {
  fl_method_call_respond_error(call, code, message, nullptr, nullptr);
}

void method_call(FlMethodChannel*, FlMethodCall* call, gpointer) {
  const char* method = fl_method_call_get_name(call);
  if (std::strcmp(method, "configuration") == 0) {
    g_autoptr(FlValue) result = fl_value_new_map();
    fl_value_set_string_take(result, "saved", fl_value_new_string(saved_selection().c_str()));
    fl_value_set_string_take(result, "startup", fl_value_new_string(startup.c_str()));
    fl_value_set_string_take(result, "warning", fl_value_new_string(warning.c_str()));
    fl_method_call_respond_success(call, result, nullptr);
  } else if (std::strcmp(method, "select") == 0) {
    FlValue* args = fl_method_call_get_args(call);
    if (!args || fl_value_get_type(args) != FL_VALUE_TYPE_STRING ||
        !validate(fl_value_get_string(args))) {
      respond_error(call, "unsupported_adapter", "Adapter unavailable or unsupported. Multiple NVIDIA devices require provider-specific OS configuration.");
      return;
    }
    g_autofree gchar* folder = g_build_filename(g_get_user_config_dir(), "protocol106", nullptr);
    if (g_mkdir_with_parents(folder, S_IRWXU) != 0) {
      respond_error(call, "preferences", "Could not create graphics preferences.");
      return;
    }
    g_autoptr(GKeyFile) config = g_key_file_new();
    g_key_file_set_string(config, "graphics", "adapter", fl_value_get_string(args));
    g_autofree gchar* contents = g_key_file_to_data(config, nullptr, nullptr);
    g_autofree gchar* path = config_path();
    g_autoptr(GError) error = nullptr;
    if (!g_file_set_contents(path, contents, -1, &error)) {
      respond_error(call, "preferences", error->message);
      return;
    }
    fl_method_call_respond_success(call, nullptr, nullptr);
  } else if (std::strcmp(method, "restart") == 0) {
    g_autofree gchar* executable = g_file_read_link("/proc/self/exe", nullptr);
    if (!executable) { respond_error(call, "restart", "Executable unavailable."); return; }
    const gsize length = restart_arguments ? g_strv_length(restart_arguments) : 0;
    g_auto(GStrv) argv = g_new0(gchar*, length + 2);
    argv[0] = g_strdup(executable);
    for (gsize i = 0; i < length; i++) argv[i + 1] = g_strdup(restart_arguments[i]);
    // Use the pre-selection environment so returning to Auto removes our offload flags.
    g_auto(GStrv) env = g_strdupv(original_environment);
    env = g_environ_unsetenv(env, "P106_GPU");
    // Re-exec keeps a terminal/launcher attached and reports failure in-place.
    // A successful exec replaces this engine; its pending Dart call ends with it.
    execve(executable, argv, env);
    respond_error(call, "restart", g_strerror(errno));
  } else {
    fl_method_call_respond_not_implemented(call, nullptr);
  }
}
}  // namespace

void gpu_preferences_prepare() {
  original_environment = g_get_environ();
  const gchar* override_id = g_getenv("P106_GPU");
  startup = override_id ? override_id : saved_selection();
  if (!validate(startup)) {
    warning = "Saved adapter is unavailable; using the system default.";
    startup = "auto";
  }
  if (startup == "auto") return;
  if (device_driver(startup) == "nvidia") {
    g_unsetenv("DRI_PRIME");
    g_setenv("__NV_PRIME_RENDER_OFFLOAD", "1", TRUE);
    g_setenv("__GLX_VENDOR_LIBRARY_NAME", "nvidia", TRUE);
    g_setenv("__VK_LAYER_NV_optimus", "NVIDIA_only", TRUE);
  } else {
    g_unsetenv("__NV_PRIME_RENDER_OFFLOAD");
    g_unsetenv("__NV_PRIME_RENDER_OFFLOAD_PROVIDER");
    g_unsetenv("__GLX_VENDOR_LIBRARY_NAME");
    g_unsetenv("__VK_LAYER_NV_optimus");
    g_autofree gchar* pci = g_strdup(startup.c_str());
    g_strdelimit(pci, ":.", '_');
    g_autofree gchar* prime = g_strconcat("pci-", pci, nullptr);
    g_setenv("DRI_PRIME", prime, TRUE);
  }
}

void gpu_preferences_register(FlView* view, GtkApplication*, char** arguments) {
  restart_arguments = g_strdupv(arguments);
  g_autoptr(FlStandardMethodCodec) codec = fl_standard_method_codec_new();
  g_autoptr(FlMethodChannel) channel = fl_method_channel_new(
      fl_engine_get_binary_messenger(fl_view_get_engine(view)),
      "protocol106/graphics", FL_METHOD_CODEC(codec));
  fl_method_channel_set_method_call_handler(channel, method_call, nullptr, nullptr);
}

void gpu_preferences_diagnostics() {
  g_print("GPU_LAUNCH=%s DRI_PRIME=%s NVIDIA_OFFLOAD=%s WARNING=%s\n", startup.c_str(),
          g_getenv("DRI_PRIME") ? g_getenv("DRI_PRIME") : "unset",
          g_getenv("__NV_PRIME_RENDER_OFFLOAD") ? g_getenv("__NV_PRIME_RENDER_OFFLOAD") : "unset",
          warning.c_str());
}
