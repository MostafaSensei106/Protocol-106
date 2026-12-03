import 'dart:math' as math;

import 'package:vector_math/vector_math.dart';

class ForestPlant {
  ForestPlant(this.position, this.height, this.yaw, this.variant);
  final Vector3 position;
  final double height, yaw;
  final int variant;
}

/// The same seed drives visible trunks and their collision volumes.
class ForestLayout {
  ForestLayout() {
    final random = math.Random(106);
    for (var attempt = 0; attempt < 1200 && trees.length < 105; attempt++) {
      final px = random.nextDouble() * 106 - 53;
      final pz = random.nextDouble() * 106 - 53;
      if (px * px / (13 * 13) + pz * pz / (17 * 17) < 1) continue;
      if ((px - math.sin(pz * .08) * 4).abs() < 2) continue;
      if (trees.any(
        (tree) => (tree.position - Vector3(px, 0, pz)).length2 < 25,
      )) {
        continue;
      }
      trees.add(
        ForestPlant(
          Vector3(px, 0, pz),
          6 + random.nextDouble() * 5,
          random.nextDouble() * math.pi * 2,
          0,
        ),
      );
    }
    for (var i = 0; i < 320; i++) {
      final x = random.nextDouble() * 100 - 50;
      final z = random.nextDouble() * 100 - 50;
      if (x.abs() < 10 && z > -11 && z < 13) continue;
      undergrowth.add(
        ForestPlant(
          Vector3(x, 0, z),
          .35 + random.nextDouble() * .55,
          random.nextDouble() * math.pi * 2,
          i % 4 == 0 ? 1 : 0,
        ),
      );
    }
  }
  final trees = <ForestPlant>[];
  final undergrowth = <ForestPlant>[];
}
