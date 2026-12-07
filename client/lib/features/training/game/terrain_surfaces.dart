import 'dart:math' as math;

import 'terrain_layout.dart';

typedef TerrainWeights = ({double forest, double stone, double soil});

/// World-space masks keep neighbouring chunks continuous and paths readable.
TerrainWeights terrainWeights(TerrainLayout terrain, double x, double z) {
  double smooth(double edge0, double edge1, double value) {
    final t = ((value - edge0) / (edge1 - edge0)).clamp(0.0, 1.0);
    return t * t * (3 - 2 * t);
  }

  double trail(double ax, double az, double bx, double bz) {
    final dx = bx - ax, dz = bz - az;
    final t = (((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz)).clamp(
      0.0,
      1.0,
    );
    final distance = math.sqrt(
      math.pow(x - ax - t * dx, 2) + math.pow(z - az - t * dz, 2),
    );
    final edge = math.sin(x * 1.3 + z * .7) * .22 + math.sin(z * 2.1) * .12;
    return 1 - smooth(.7, 2.3, distance + edge);
  }

  final riverDistance = (x - terrain.riverX(z)).abs();
  final bank = 1 - smooth(3.5, 6.8, riverDistance);
  final slope = 1 - smooth(.78, .96, terrain.normal(x, z).y);
  final path = math.max(
    trail(-23, -7, -9, 0),
    math.max(trail(-9, 0, -9, 28), trail(-9, 28, -25, 26)),
  );
  final range =
      (1 - smooth(9.5, 13, x.abs())) *
      smooth(-13, -9, z) *
      (1 - smooth(36, 40, z));
  final stone = math.max(slope * .85, range * .9);
  final soil = math.max(bank * .9, path * .92) * (1 - stone);
  return (forest: 1 - stone - soil, stone: stone, soil: soil);
}
