import 'dart:math' as math;

import 'package:vector_math/vector_math.dart';

import 'kinematic_body.dart';

/// A bounded lightweight prop solver on the game's fixed simulation clock.
/// Rotating support bounds keep long weapons out of walls and gallery floors.
class DroppedWeaponBody {
  DroppedWeaponBody(
    this.position,
    this.velocity,
    this.rotation,
    this.angularVelocity, {
    required this.halfExtents,
  });

  final Vector3 position, velocity, angularVelocity, halfExtents;
  final Quaternion rotation;
  bool sleeping = false;
  double _stillTime = 0;
  int contacts = 0;

  Vector3 _support(Quaternion orientation) {
    final basis = orientation.asRotationMatrix();
    final x = basis.transformed(Vector3(halfExtents.x, 0, 0));
    final y = basis.transformed(Vector3(0, halfExtents.y, 0));
    final z = basis.transformed(Vector3(0, 0, halfExtents.z));
    return Vector3(
      x.x.abs() + y.x.abs() + z.x.abs(),
      x.y.abs() + y.y.abs() + z.y.abs(),
      x.z.abs() + y.z.abs() + z.z.abs(),
    );
  }

  bool _overlap(Vector3 at, Vector3 extent, CollisionBox box) {
    final low = box.min, high = box.max;
    return at.x + extent.x > low.x + 1e-5 &&
        at.x - extent.x < high.x - 1e-5 &&
        at.y + extent.y > low.y + 1e-5 &&
        at.y - extent.y < high.y - 1e-5 &&
        at.z + extent.z > low.z + 1e-5 &&
        at.z - extent.z < high.z - 1e-5;
  }

  bool canOccupy(
    Iterable<CollisionBox> boxes,
    double Function(double, double) floorAt,
  ) {
    final extent = _support(rotation);
    return position.y - extent.y >= floorAt(position.x, position.z) - .001 &&
        !boxes.any((box) => _overlap(position, extent, box));
  }

  void step(
    double dt,
    List<CollisionBox> boxes, {
    required double Function(double, double) floorAt,
    required Vector3 min,
    required Vector3 max,
  }) {
    if (sleeping || !dt.isFinite || dt <= 0) return;
    final count = (velocity.length * dt / .035).ceil().clamp(1, 16);
    final h = dt / count;
    var supported = false;
    for (var step = 0; step < count; step++) {
      velocity.y -= 9.81 * h;
      final spin = angularVelocity.length;
      if (spin > .001) {
        final proposed =
            (Quaternion.axisAngle(angularVelocity / spin, spin * h) * rotation)
                .normalized();
        final extent = _support(proposed);
        if (position.y - extent.y >= floorAt(position.x, position.z) &&
            !boxes.any((box) => _overlap(position, extent, box))) {
          rotation.setFrom(proposed);
        } else {
          angularVelocity.scale(.68);
        }
      }
      final extent = _support(rotation);
      for (var axis = 0; axis < 3; axis++) {
        final delta = velocity[axis] * h;
        if (delta.abs() < 1e-8) continue;
        var next = position[axis] + delta;
        final before = next;
        final candidate = position.clone()..[axis] = next;
        for (final box in boxes) {
          if (!_overlap(candidate, extent, box)) continue;
          final edge = delta > 0
              ? box.min[axis] - extent[axis]
              : box.max[axis] + extent[axis];
          next = delta > 0 ? math.min(next, edge) : math.max(next, edge);
          candidate[axis] = next;
        }
        if (axis == 1) {
          next = math.max(next, floorAt(candidate.x, candidate.z) + extent.y);
        } else {
          next = next.clamp(min[axis] + extent[axis], max[axis] - extent[axis]);
        }
        position[axis] = next;
        if ((next - before).abs() > 1e-7) {
          if (velocity[axis].abs() > .7) contacts++;
          velocity[axis] *= -.22;
          angularVelocity.scale(.72);
          if (axis == 1 && delta < 0) {
            supported = true;
            final friction = math.exp(-9 * h);
            velocity.x *= friction;
            velocity.z *= friction;
            if (velocity.y.abs() < .2) velocity.y = 0;
          }
        }
      }
      velocity.scale(math.exp(-.08 * h));
    }
    if (supported && velocity.length2 < .035 && angularVelocity.length2 < .12) {
      _stillTime += dt;
      if (_stillTime > .35) {
        sleeping = true;
        velocity.setZero();
        angularVelocity.setZero();
      }
    } else {
      _stillTime = 0;
    }
  }
}
