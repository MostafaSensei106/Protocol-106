/// Raw relative mouse input. Orientation never waits on a physics tick or filter.
class FpsMouseLook {
  double yaw = 0, pitch = 0;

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

  void reset() {
    yaw = 0;
    pitch = 0;
  }
}
