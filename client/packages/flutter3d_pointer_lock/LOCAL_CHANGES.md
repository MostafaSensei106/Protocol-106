Based on flutter3d_pointer_lock 0.5.0 (MIT, see LICENSE).

Linux connects to the FlView child GtkEventBox generic event signal. Flutter consumes motion at that child before the parent FlView receives it. Only captured motion is consumed; mouse buttons continue to Flutter. The event subscription reports the current capture state so an early capture is not lost. Other platforms retain the upstream implementation.
