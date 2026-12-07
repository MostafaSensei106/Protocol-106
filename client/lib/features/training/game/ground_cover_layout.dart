import 'dart:math' as math;

import 'package:vector_math/vector_math.dart';

class GroundPlant {
  GroundPlant(this.position, this.height, this.yaw, this.variant);
  final Vector3 position;
  final double height, yaw;
  final int variant;
}

class GroundCoverLayout {
  GroundCoverLayout.empty();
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
