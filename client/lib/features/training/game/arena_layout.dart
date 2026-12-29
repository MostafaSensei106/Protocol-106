import 'dart:math' as math;

import 'package:vector_math/vector_math.dart';

import '../../../core/physics/kinematic_body.dart';
import '../../../core/levels/level_manifest.dart';
import 'ground_cover_layout.dart';
import 'terrain_layout.dart';
import 'facility_layout.dart';
import 'shot_impact.dart';

class ArenaBox extends CollisionBox {
  ArenaBox(
    Vector3 center,
    Vector3 size, {
    this.kind = ArenaBoxKind.cover,
    this.name = '',
    Quaternion? rotation,
  }) : localSize = size.clone(),
       rotation = rotation?.clone(),
       super(center, _bounds(size, rotation));
  final String name;
  final ArenaBoxKind kind;
  final Vector3 localSize;
  final Quaternion? rotation;
  static Vector3 _bounds(Vector3 size, Quaternion? rotation) {
    if (rotation == null) return size;
    final basis = rotation.asRotationMatrix();
    final x = basis.transformed(Vector3(size.x, 0, 0));
    final y = basis.transformed(Vector3(0, size.y, 0));
    final z = basis.transformed(Vector3(0, 0, size.z));
    return Vector3(
      x.x.abs() + y.x.abs() + z.x.abs(),
      x.y.abs() + y.y.abs() + z.y.abs(),
      x.z.abs() + y.z.abs() + z.z.abs(),
    );
  }

  ImpactSurface get impactSurface => switch (kind) {
    ArenaBoxKind.rangeFrame ||
    ArenaBoxKind.rangeRoof ||
    ArenaBoxKind.rangeBalcony ||
    ArenaBoxKind.rack ||
    ArenaBoxKind.container ||
    ArenaBoxKind.cladding ||
    ArenaBoxKind.shutter ||
    ArenaBoxKind.rust => ImpactSurface.metal,
    ArenaBoxKind.platform ||
    ArenaBoxKind.cabin ||
    ArenaBoxKind.timber => ImpactSurface.wood,
    ArenaBoxKind.rangeGlass => ImpactSurface.glass,
    ArenaBoxKind.rubber => ImpactSurface.rubber,
    ArenaBoxKind.gravel => ImpactSurface.soil,
    _ => ImpactSurface.stone,
  };

  Vector3 surfaceNormalAt(Vector3 point) {
    final rotation = this.rotation;
    if (rotation != null) {
      final basis = rotation.asRotationMatrix();
      final local = basis.transposed().transformed(point - center);
      return basis.transformed(
        ArenaBox(Vector3.zero(), localSize).surfaceNormalAt(local),
      );
    }
    final low = min, high = max;
    var distance = double.infinity;
    var normal = Vector3(0, 1, 0);
    for (var axis = 0; axis < 3; axis++) {
      for (final side in [-1.0, 1.0]) {
        final edge = side < 0 ? low[axis] : high[axis];
        final delta = (point[axis] - edge).abs();
        if (delta < distance) {
          distance = delta;
          normal = Vector3.zero()..[axis] = side;
        }
      }
    }
    return normal;
  }

  double? rayDistance(Vector3 origin, Vector3 direction, {double limit = 100}) {
    final rotation = this.rotation;
    if (rotation != null) {
      final inverse = rotation.asRotationMatrix().transposed();
      return ArenaBox(Vector3.zero(), localSize).rayDistance(
        inverse.transformed(origin - center),
        inverse.transformed(direction),
        limit: limit,
      );
    }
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
  asphalt,
  cladding,
  shutter,
  rust,
  timber,
  brick,
  rubber,
  gravel,
}

class ArenaLayout {
  ArenaLayout()
    : groundCover = GroundCoverLayout.facility(),
      terrain = TerrainLayout.flat(0),
      min = FacilityLayout.min,
      max = FacilityLayout.max {
    for (final block in FacilityLayout().blocks) {
      boxes.add(
        ArenaBox(
          block.center,
          block.size,
          name: block.name,
          rotation: block.rotation,
          kind: switch (block.surface) {
            FacilitySurface.concrete => ArenaBoxKind.rangeWall,
            FacilitySurface.floor => ArenaBoxKind.rangeFloor,
            FacilitySurface.steel => ArenaBoxKind.rangeFrame,
            FacilitySurface.deck => ArenaBoxKind.rangeBalcony,
            FacilitySurface.glass => ArenaBoxKind.rangeGlass,
            FacilitySurface.rack => ArenaBoxKind.rack,
            FacilitySurface.asphalt => ArenaBoxKind.asphalt,
            FacilitySurface.cladding => ArenaBoxKind.cladding,
            FacilitySurface.shutter => ArenaBoxKind.shutter,
            FacilitySurface.rust => ArenaBoxKind.rust,
            FacilitySurface.timber => ArenaBoxKind.timber,
            FacilitySurface.brick => ArenaBoxKind.brick,
            FacilitySurface.rubber => ArenaBoxKind.rubber,
            FacilitySurface.gravel => ArenaBoxKind.gravel,
          },
        ),
      );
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
