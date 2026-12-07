import 'dart:math' as math;

import 'package:vector_math/vector_math.dart';

import '../../../core/physics/kinematic_body.dart';
import '../../../core/levels/level_manifest.dart';
import 'ground_cover_layout.dart';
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

enum ArenaBoxKind {
  wall,
  cover,
  platform,
  rack,
  cabin,
  container,
  rangeFrame,
  rangeWall,
  rangeRoof,
  rangeBalcony,
}

class ArenaLayout {
  ArenaLayout()
    : groundCover = GroundCoverLayout(),
      terrain = TerrainLayout(),
      min = Vector3(-halfSize, -10, -halfSize),
      max = Vector3(halfSize, 30, halfSize) {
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
    _buildShootingHouse();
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
  void _buildShootingHouse() {
    void part(Vector3 center, Vector3 size, ArenaBoxKind kind) =>
        boxes.add(ArenaBox(center, size, kind: kind));
    for (final side in [-1.0, 1.0]) {
      for (final z in [-10.0, 0.0, 10.0, 20.0, 30.0, 40.0]) {
        part(
          Vector3(side * 15, 4, z),
          Vector3(.24, 8, .24),
          ArenaBoxKind.rangeFrame,
        );
        part(
          Vector3(side * 8.5, 8.05, z + 4.9),
          Vector3(12.7, .14, 9.8),
          ArenaBoxKind.rangeRoof,
        );
        if (z < 40) {
          part(
            Vector3(side * 15, .55, z + 5),
            Vector3(.16, 1.1, 9.8),
            ArenaBoxKind.rangeWall,
          );
          part(
            Vector3(side * 15, 6.7, z + 5),
            Vector3(.16, 2.5, 9.8),
            ArenaBoxKind.rangeWall,
          );
          part(
            Vector3(side * 15, 4.0, z + 5),
            Vector3(.16, .12, 9.8),
            ArenaBoxKind.rangeFrame,
          );
        }
      }
      for (var i = 0; i < 12; i++) {
        part(
          Vector3(side * 12.8, (i + 1) * .125, 18 + i * .55),
          Vector3(1.8, (i + 1) * .25, .55),
          ArenaBoxKind.rangeBalcony,
        );
      }
    }
    // Target façades keep an open ground-level central passage and windows
    // above the balcony. No concrete wall closes the range lanes.
    for (final z in [26.0, 35.0]) {
      for (final side in [-1.0, 1.0]) {
        part(
          Vector3(side * 7, 1.4, z),
          Vector3(10, 2.8, .15),
          ArenaBoxKind.rangeWall,
        );
        part(
          Vector3(side * 7, 6.5, z),
          Vector3(10, 1.7, .15),
          ArenaBoxKind.rangeWall,
        );
        part(
          Vector3(side * 7, 3.0, z - .8),
          Vector3(10, .2, 2.4),
          ArenaBoxKind.rangeBalcony,
        );
        part(
          Vector3(side * 7, 3.7, z - 2),
          Vector3(10, .07, .07),
          ArenaBoxKind.rangeFrame,
        );
        for (final x in [3.0, 7.0, 11.0]) {
          part(
            Vector3(side * x, 3.35, z - 2),
            Vector3(.06, .7, .06),
            ArenaBoxKind.rangeFrame,
          );
        }
      }
      for (final x in [-12.0, -8.0, -4.0, 4.0, 8.0, 12.0]) {
        part(
          Vector3(x, 4.2, z),
          Vector3(.18, 2.8, .18),
          ArenaBoxKind.rangeFrame,
        );
      }
    }
    part(Vector3(0, 3.8, 40), Vector3(30, 7.6, .2), ArenaBoxKind.rangeWall);
  }

  ArenaLayout.fromLevel(LevelManifest level)
    : groundCover = GroundCoverLayout.empty(),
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
  final GroundCoverLayout groundCover;
  final TerrainLayout terrain;
  final Vector3 min, max;
  static const halfSize = 55.0;
  final boxes = <ArenaBox>[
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
