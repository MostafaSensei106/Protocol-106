import 'dart:math' as math;

/// Shared breaker clock for shoreline geometry, spray and the environmental mix.
abstract final class SurfTiming {
  static const period = 7.2;
  static double phase(double z, double time) => (time / period + z * .013) % 1;
  static double impact(double z, double time) {
    final p = phase(z, time);
    return math.exp(-math.pow((p - .4) / .095, 2));
  }
}
