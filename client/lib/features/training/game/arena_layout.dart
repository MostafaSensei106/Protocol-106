import 'dart:math' as math;

import 'package:vector_math/vector_math.dart';

import '../../../core/physics/kinematic_body.dart';
import '../../../core/levels/level_manifest.dart';
import 'forest_layout.dart';
import 'terrain_layout.dart';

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

enum ArenaBoxKind { wall, cover, platform, rack, trunk, cabin, container }

class ArenaLayout {
  ArenaLayout()
    : forest = ForestLayout(),
      terrain = TerrainLayout(),
      min = Vector3(-halfSize, -10, -halfSize),
      max = Vector3(halfSize, 30, halfSize) {
    for (final tree in forest.trees) {
      boxes.add(
        ArenaBox(
          tree.position +
              Vector3(
                0,
                terrain.height(tree.position.x, tree.position.z) +
                    tree.height / 2,
                0,
              ),
          Vector3(.45, tree.height, .45),
          kind: ArenaBoxKind.trunk,
        ),
      );
    }
    for (final site in [Vector3(-23, 1, -7), Vector3(-25, 4, 26)]) {
      void part(Vector3 offset, Vector3 size) =>
          boxes.add(ArenaBox(site + offset, size, kind: ArenaBoxKind.cabin));
      part(Vector3(0, .10, 0), Vector3(6, .2, 5));
      part(Vector3(-3, 1.5, 0), Vector3(.18, 3, 5));
      part(Vector3(3, 1.5, 0), Vector3(.18, 3, 5));
      part(Vector3(0, 1.5, 2.5), Vector3(6, 3, .18));
      part(Vector3(-2, 1.5, -2.5), Vector3(2, 3, .18));
      part(Vector3(2, 1.5, -2.5), Vector3(2, 3, .18));
      part(Vector3(0, 2.8, -2.5), Vector3(2, .4, .18));
      part(Vector3(0, -.05, -3.4), Vector3(6, .25, 1.8));
      part(Vector3(0, -.3, -4.1), Vector3(2, .3, .8));
      part(Vector3(0, -.55, -4.7), Vector3(2, .3, .8));
      part(Vector3(0, -.8, -5.3), Vector3(2, .3, .8));
    }
    for (final site in [Vector3(8, 0, -8), Vector3(-8, 0, 29)]) {
      for (final part in [
        (Vector3(0, 1.4, 1.45), Vector3(6, 2.8, .14)),
        (Vector3(0, 1.4, -1.45), Vector3(6, 2.8, .14)),
        (Vector3(3, 1.4, 0), Vector3(.14, 2.8, 3)),
        (Vector3(0, 2.8, 0), Vector3(6, .14, 3)),
        (Vector3(0, .08, 0), Vector3(6, .16, 3)),
      ]) {
        boxes.add(
          ArenaBox(site + part.$1, part.$2, kind: ArenaBoxKind.container),
        );
      }
    }
    final bridgeX = terrain.riverX(4);
    boxes.add(
      ArenaBox(
        Vector3(bridgeX, -.05, 4),
        Vector3(12, .3, 3),
        kind: ArenaBoxKind.cabin,
      ),
    );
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
  ArenaLayout.fromLevel(LevelManifest level)
    : forest = ForestLayout.empty(),
      terrain = TerrainLayout.flat(level.floorHeight),
      min = level.min.clone(),
      max = level.max.clone() {
    boxes
      ..clear()
      ..addAll(
        level.colliders.map(
          (box) => ArenaBox(box.center.clone(), box.size.clone()),
        ),
      );
  }
  final ForestLayout forest;
  final TerrainLayout terrain;
  final Vector3 min, max;
  static const halfSize = 55.0;
  final boxes = <ArenaBox>[
    ArenaBox(Vector3(0, 1.5, 39), Vector3(28, 3, 2.5)),
    ArenaBox(Vector3(-15, 1.0, 19), Vector3(1.5, 2, 38)),
    ArenaBox(Vector3(15, 1.0, 19), Vector3(1.5, 2, 38)),
    ArenaBox(Vector3(-6, .5, 9), Vector3(2, 1, .8)),
    ArenaBox(Vector3(6, .5, 9), Vector3(2, 1, .8)),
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
