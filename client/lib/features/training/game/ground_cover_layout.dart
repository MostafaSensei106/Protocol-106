import 'dart:math' as math;

import 'package:vector_math/vector_math.dart';

import 'coastal_landscape.dart';

class GroundPlant {
  GroundPlant(this.position, this.height, this.yaw, this.variant);
  final Vector3 position;
  final double height, yaw;
  final int variant;
}

class GroundCoverLayout {
  GroundCoverLayout.empty();
  GroundCoverLayout.facility() {
    final random = math.Random(10642);
    // Meadows occupy the actual mountain foothills, never the paved compound.
    for (var cluster = 0; cluster < 180 && plants.length < 1100; cluster++) {
      final cx = 26 + random.nextDouble() * 160;
      final cz = -125 + random.nextDouble() * 340;
      if (coastalVegetationCover(cx, cz) < .12) continue;
      final radius = 3 + random.nextDouble() * 5;
      for (var i = 0; i < 20 && plants.length < 1100; i++) {
        final angle = random.nextDouble() * math.pi * 2;
        final r = radius * math.sqrt(random.nextDouble());
        final x = cx + math.cos(angle) * r, z = cz + math.sin(angle) * r;
        if (x < 24.5 || coastalVegetationCover(x, z) < .08) continue;
        final y = coastalRenderedHeight(x, z);
        if (y < .5 || y > 34) continue;
        plants.add(
          GroundPlant(
            Vector3(x, y - .025, z),
            .28 + random.nextDouble() * .58,
            random.nextDouble() * math.pi * 2,
            i % 8 == 0 ? 1 : 0,
          ),
        );
      }
    }
  }

  GroundCoverLayout() {
    final random = math.Random(106);
    for (var i = 0; i < 320; i++) {
      final x = random.nextDouble() * 100 - 50;
      final z = random.nextDouble() * 100 - 50;
      if (x.abs() < 14 && z > -12 && z < 40) continue;
      plants.add(
        GroundPlant(
          Vector3(x, 0, z),
          .35 + random.nextDouble() * .55,
          random.nextDouble() * math.pi * 2,
          i % 4 == 0 ? 1 : 0,
        ),
      );
    }
  }
  final plants = <GroundPlant>[];
}
