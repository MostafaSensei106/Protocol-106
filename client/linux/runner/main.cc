#include "my_application.h"
#include "gpu_preferences.h"
#include <cstring>

int main(int argc, char** argv) {
  gpu_preferences_prepare();
  if (argc == 2 && std::strcmp(argv[1], "--graphics-diagnostics") == 0) {
    gpu_preferences_diagnostics();
    return 0;
  }
  // GTK 3 pointer capture needs X11 warping for unrestricted FPS look.
  gdk_set_allowed_backends("x11,wayland");
  g_autoptr(MyApplication) app = my_application_new();
  return g_application_run(G_APPLICATION(app), argc, argv);
}
