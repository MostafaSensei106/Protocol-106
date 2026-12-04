import 'dart:math' as math;

import 'package:vector_math/vector_math.dart';

/// Artistic presets. Solar direction uses a latitude/declination model rather
/// than the device clock, so a paused session and captures stay reproducible.
enum SkyPreset {
  clear(12, .35, 0),
  dawn(6.3, .42, 0),
  sunset(17.7, .48, .05),
  overcast(12, .95, .8),
  storm(15, 1, 1),
  night(0, .35, .1);

  const SkyPreset(this.hour, this.coverage, this.overcastAmount);
  final double hour, coverage, overcastAmount;
}

final class SkyClock {
  double hour = 12;
  double cloudSeconds = 0;

  void reset(double time) => hour = time % 24;

  void advance(double dt, {required bool cycle, required double dayMinutes}) {
    if (!dt.isFinite || dt <= 0) return;
    cloudSeconds += dt;
    if (cycle) hour = (hour + dt * 24 / (dayMinutes.clamp(1, 120) * 60)) % 24;
  }

  Vector3 get sunDirection => solarDirection(hour);
  double get daylight => ((sunDirection.y + .12) / .35).clamp(0, 1);
  double get sunlight => (sunDirection.y / .18).clamp(0, 1);
  double get nightLightGain {
    final t = ((.08 - sunDirection.y) / .16).clamp(0.0, 1.0);
    return t * t * (3 - 2 * t);
  }

  double get warmth => (1 - sunDirection.y.abs() / .4).clamp(0, 1);
  Vector3 get sunColor => Vector3(1, .98 - warmth * .4, .95 - warmth * .65);
}

/// +X east, +Y up, -Z north; equinox at latitude 30 degrees by default.
Vector3 solarDirection(
  double hour, {
  double latitude = 30,
  double declination = 0,
}) {
  final angle = (hour % 24 - 12) * math.pi / 12;
  final lat = latitude * math.pi / 180;
  final dec = declination * math.pi / 180;
  return Vector3(
    -math.cos(dec) * math.sin(angle),
    math.sin(lat) * math.sin(dec) +
        math.cos(lat) * math.cos(dec) * math.cos(angle),
    math.sin(lat) * math.cos(dec) * math.cos(angle) -
        math.cos(lat) * math.sin(dec),
  ).normalized();
}
