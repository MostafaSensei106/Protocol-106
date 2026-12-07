#ifndef PROTOCOL106_GPU_PREFERENCES_H_
#define PROTOCOL106_GPU_PREFERENCES_H_

#include <flutter_linux/flutter_linux.h>
#include <gtk/gtk.h>

void gpu_preferences_prepare();
void gpu_preferences_register(FlView* view, GtkApplication* application,
                              char** arguments);
void gpu_preferences_diagnostics();

#endif
