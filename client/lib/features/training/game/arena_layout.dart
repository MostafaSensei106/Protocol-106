import 'dart:math' as math;

import 'package:vector_math/vector_math.dart';

import '../../../core/physics/kinematic_body.dart';
import 'forest_layout.dart';

class ArenaBox extends CollisionBox {
  ArenaBox(super.center, super.size, {this.kind = ArenaBoxKind.cover});
  final ArenaBoxKind kind;

  double? rayDistance(Vector3 origin, Vector3 direction, {double limit = 100}) {
    var near = 0.0, far = limit;
    final low = min, high = max;
    for (var axis = 0; axis < 3; axis++) {
      if (direction[axis].abs() < 1e-9) {
        if (origin[axis] < low[axis] || origin[axis] > high[axis]) return null;
        continue;
      }
      var a = (low[axis] - origin[axis]) / direction[axis];
      var b = (high[axis] - origin[axis]) / direction[axis];
      if (a > b) {
        final swap = a;
        a = b;
        b = swap;
      }
      near = math.max(near, a);
      far = math.min(far, b);
      if (near > far) return null;
    }
    return near;
  }
}

enum ArenaBoxKind { wall, cover, platform, rack, trunk }

class ArenaLayout {
  ArenaLayout() {
    for (final tree in forest.trees) {
      boxes.add(
        ArenaBox(
          tree.position + Vector3(0, tree.height / 2, 0),
          Vector3(.45, tree.height, .45),
          kind: ArenaBoxKind.trunk,
        ),
      );
    }
    for (final x in [-9.0, 9.0]) {
      for (final z in [-6.0, -2.0, 2.0]) {
        boxes.add(
          ArenaBox(
            Vector3(x, 0.4, z),
            Vector3(1.8, 0.8, 1.0),
            kind: ArenaBoxKind.rack,
          ),
        );
      }
    }
  }
  final forest = ForestLayout();
  static const halfSize = 55.0;
  final boxes = <ArenaBox>[
    ArenaBox(Vector3(-4, 0.7, 0), Vector3(2.6, 1.4, 2.6)),
    ArenaBox(Vector3(4, 0.7, 1.3), Vector3(2.6, 1.4, 2.6)),
    ArenaBox(
      Vector3(-7, 0.4, 4),
      Vector3(2, 0.8, 2),
      kind: ArenaBoxKind.platform,
    ),
    ArenaBox(Vector3(7, 0.6, -3), Vector3(2.2, 1.2, 2.2)),
    ArenaBox(
      Vector3(0, 0.35, 4.5),
      Vector3(2.4, 0.7, 1.2),
      kind: ArenaBoxKind.platform,
    ),
  ];
}
