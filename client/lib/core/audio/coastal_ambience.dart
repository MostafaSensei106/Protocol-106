import 'dart:math' as math;

import 'package:vector_math/vector_math.dart';

import '../rendering/surf_timing.dart';

/// Shared wind envelope for the coastal sound mix; simulation time pauses it.
abstract final class CoastalAmbience {
  static const windAsset = 'assets/resources/environment/coastal_wind.ogg';
  static const surfAsset = 'assets/resources/environment/coastal_surf.ogg';

  static ({double wind, double surf, double pan}) mix(
    Vector3 position,
    double yaw,
    double time, {
    double? enclosure,
  }) {
    double smooth(double v) {
      final t = v.clamp(0.0, 1.0);
      return t * t * (3 - 2 * t);
    }

    final interior =
        enclosure ??
        smooth((14.7 - position.x.abs()) / 2.5) *
            smooth((position.z - 1) / 3) *
            smooth((41 - position.z) / 3);
    final shelter = 1 - interior * .78;
    final coastDistance = (position.x + 32).abs();
    final breaking = SurfTiming.impact(position.z, time);
    final surf =
        (.36 + .64 * math.exp(-coastDistance / 38)) *
        shelter *
        (.82 + .25 * breaking);
    final gust = .6 + .22 * math.sin(time * .17) + .12 * math.sin(time * .43);
    return (
      wind: (.18 + .18 * gust) * shelter,
      surf: surf,
      pan: (-math.cos(yaw) * .55).clamp(-1, 1),
    );
  }
}
