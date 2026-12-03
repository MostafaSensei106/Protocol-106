import 'dart:math' as math;

import 'package:vector_math/vector_math.dart';

class ArenaBox {
  ArenaBox(this.center, this.size, {this.kind = ArenaBoxKind.cover});
  final Vector3 center, size;
  final ArenaBoxKind kind;
  Vector3 get min => center - size * 0.5;
  Vector3 get max => center + size * 0.5;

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

enum ArenaBoxKind { wall, cover, platform, rack }

class ArenaLayout {
  ArenaLayout() {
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
  static const halfSize = 12.0;
  static const ceiling = 7.0;
  final boxes = <ArenaBox>[
    ArenaBox(
      Vector3(-12.2, 3.5, 0),
      Vector3(0.4, 7, 24.8),
      kind: ArenaBoxKind.wall,
    ),
    ArenaBox(
      Vector3(12.2, 3.5, 0),
      Vector3(0.4, 7, 24.8),
      kind: ArenaBoxKind.wall,
    ),
    ArenaBox(
      Vector3(0, 3.5, 12.2),
      Vector3(24, 7, 0.4),
      kind: ArenaBoxKind.wall,
    ),
    ArenaBox(
      Vector3(0, 3.5, -12.2),
      Vector3(24, 7, 0.4),
      kind: ArenaBoxKind.wall,
    ),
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
