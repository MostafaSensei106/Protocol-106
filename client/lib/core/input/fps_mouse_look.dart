import 'dart:math' as math;

/// Raw relative mouse input. Orientation never waits on a physics tick or filter.
///
/// [yaw] and [pitch] are radians. A mouse delta is in device counts (logical
/// pixels on Linux), so [apply] converts directly: no frame time is involved,
/// because the same physical flick must turn the view by the same angle whether
/// the frame rate is 60 or 240.
class FpsMouseLook {
  /// A single event is never allowed to spin the view more than a full turn.
  /// This is a corruption guard (focus changes, driver glitches), not a speed
  /// limit: it stays far above anything a real flick produces.
  static const _maxDelta = 2000.0;

  /// Time constant of the optional visual filter, in seconds. Low enough to
  /// remove micro-jitter without the camera feeling heavy.
  static const _smoothTau = 0.05;

  double yaw = 0, pitch = 0;
  double visualYaw = 0, visualPitch = 0;

  /// [sensitivity] is radians per mouse count.
  void apply(
    double dx,
    double dy,
    double sensitivity, {
    bool invertY = false,
    double aimScale = 1,
  }) {
    if (!dx.isFinite || !dy.isFinite || !sensitivity.isFinite) return;
    final scale = sensitivity * aimScale;
    if (!scale.isFinite) return;
    yaw += dx.clamp(-_maxDelta, _maxDelta) * scale;
    pitch =
        (pitch + dy.clamp(-_maxDelta, _maxDelta) * scale * (invertY ? 1 : -1))
            .clamp(-1.45, 1.45);
  }

  /// [smooth] is the player's optional camera filter. When off, the visual
  /// orientation follows the aim exactly, which is what a competitive shooter
  /// wants; the filter only trades a little latency for a calmer camera.
  void stepVisual(double dt, {required bool smooth}) {
    if (!smooth || dt <= 0) {
      visualYaw = yaw;
      visualPitch = pitch;
      return;
    }
    final blend = 1 - math.exp(-dt / _smoothTau);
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
