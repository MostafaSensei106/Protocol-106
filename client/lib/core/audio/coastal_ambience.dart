import 'dart:math' as math;

import 'package:vector_math/vector_math.dart';

/// Shared wind envelope for the coastal sound mix; simulation time pauses it.
abstract final class CoastalAmbience {
  static const windAsset = 'assets/resources/environment/coastal_wind.ogg';
  static const surfAsset = 'assets/resources/environment/coastal_surf.ogg';

  static ({double wind, double surf, double pan}) mix(
    Vector3 position,
    double yaw,
    double time,
  ) {
    final indoors =
        position.z > 1 && position.z < 41 && position.x.abs() < 14.7;
    final shelter = indoors ? .2 : 1.0;
    final coastDistance = (position.x + 33).abs();
    final surf = (.18 + .62 * math.exp(-coastDistance / 30)) * shelter;
    final gust = .6 + .22 * math.sin(time * .17) + .12 * math.sin(time * .43);
    return (
      wind: (.18 + .18 * gust) * shelter,
      surf: surf,
      pan: (-math.cos(yaw) * .55).clamp(-1, 1),
    );
  }
}
