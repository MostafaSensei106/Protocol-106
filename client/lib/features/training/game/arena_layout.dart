import 'dart:math' as math;

import 'package:vector_math/vector_math.dart';

import '../../../core/physics/kinematic_body.dart';
import '../../../core/levels/level_manifest.dart';
import 'ground_cover_layout.dart';
import 'terrain_layout.dart';
import 'facility_layout.dart';

class ArenaBox extends CollisionBox {
  ArenaBox(super.center, super.size, {this.kind = ArenaBoxKind.cover, this.name = ''});
  final String name;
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
  rangeFloor,
  rangeGlass,
}

class ArenaLayout {
  ArenaLayout()
    : groundCover = GroundCoverLayout.empty(),
      terrain = TerrainLayout.flat(0),
      min = FacilityLayout.min,
      max = FacilityLayout.max {
    for (final block in FacilityLayout().blocks) {
      boxes.add(ArenaBox(block.center, block.size, name: block.name, kind: switch (block.surface) {
        FacilitySurface.concrete => ArenaBoxKind.rangeWall,
        FacilitySurface.floor => ArenaBoxKind.rangeFloor,
        FacilitySurface.steel => ArenaBoxKind.rangeFrame,
        FacilitySurface.deck => ArenaBoxKind.rangeBalcony,
        FacilitySurface.glass => ArenaBoxKind.rangeGlass,
        FacilitySurface.rack => ArenaBoxKind.rack,
      }));
    }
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
  final boxes = <ArenaBox>[];
}
