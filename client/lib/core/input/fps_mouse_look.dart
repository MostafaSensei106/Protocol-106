import 'dart:math' as math;

/// Raw relative mouse input. Orientation never waits on a physics tick or filter.
class FpsMouseLook {
  double yaw = 0, pitch = 0;
  double visualYaw = 0, visualPitch = 0;

  void apply(
    double dx,
    double dy,
    double sensitivity, {
    bool invertY = false,
    double aimScale = 1,
  }) {
    if (!dx.isFinite || !dy.isFinite || !sensitivity.isFinite) return;
    final scale = sensitivity * aimScale;
    yaw += dx.clamp(-10000, 10000) * scale;
    pitch = (pitch + dy.clamp(-10000, 10000) * scale * (invertY ? 1 : -1))
        .clamp(-1.45, 1.45);
  }

  void stepVisual(double dt, {required bool smooth}) {
    if (!smooth || dt <= 0) {
      visualYaw = yaw;
      visualPitch = pitch;
      return;
    }
    final blend = 1 - math.exp(-46 * dt.clamp(0.0, 0.05));
    visualYaw += (yaw - visualYaw) * blend;
    visualPitch += (pitch - visualPitch) * blend;
  }

  void reset() {
    yaw = 0;
    pitch = 0;
    visualYaw = 0;
    visualPitch = 0;
  }
}
