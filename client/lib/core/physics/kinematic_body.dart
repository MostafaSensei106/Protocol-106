import 'dart:math' as math;

import 'package:vector_math/vector_math.dart';

/// Shared collision geometry for headless movement and scene colliders.
class CollisionBox {
  CollisionBox(this.center, this.size);
  final Vector3 center, size;
  Vector3 get min => center - size * 0.5;
  Vector3 get max => center + size * 0.5;
}

/// A fixed-step FPS body with swept axis movement and a small stair step.
/// Position refers to the feet. The renderer and input do not own this body.
class KinematicBody {
  KinematicBody({
    required this.radius,
    required this.standingHeight,
    Vector3? spawn,
  }) : position = spawn?.clone() ?? Vector3.zero();
  final double radius, standingHeight;
  final Vector3 position;
  final velocity = Vector3.zero();
  bool grounded = true;
  double stepHeight = 0.28;

  bool canOccupy(Iterable<CollisionBox> boxes, double height, {Vector3? at}) {
    final point = at ?? position;
    return !boxes.any((box) => _overlaps(point, height, box));
  }

  bool _overlaps(Vector3 point, double height, CollisionBox box) {
    final low = box.min, high = box.max;
    return point.x + radius > low.x + 1e-5 &&
        point.x - radius < high.x - 1e-5 &&
        point.z + radius > low.z + 1e-5 &&
        point.z - radius < high.z - 1e-5 &&
        point.y + height > low.y + 1e-6 &&
        point.y < high.y - 1e-6;
  }

  void move(
    Iterable<CollisionBox> boxes,
    double height,
    double dt, {
    double Function(double x, double z)? floorAt,
    Vector3 Function(double x, double z)? floorNormalAt,
    double maxSlopeRadians = math.pi / 2,
  }) {
    final onGround = grounded;
    bool terrainAllows(Vector3 from, Vector3 to) {
      if (!onGround || floorAt == null || floorNormalAt == null) return true;
      final previousFloor = floorAt(from.x, from.z);
      if (from.y > previousFloor + stepHeight) return true;
      final nextFloor = floorAt(to.x, to.z);
      return nextFloor <= previousFloor + 1e-6 ||
          floorNormalAt(to.x, to.z).y >= math.cos(maxSlopeRadians);
    }

    _moveAxis(
      0,
      velocity.x * dt,
      boxes,
      height,
      onGround,
      terrainAllows: terrainAllows,
    );
    _moveAxis(
      2,
      velocity.z * dt,
      boxes,
      height,
      onGround,
      terrainAllows: terrainAllows,
    );
    grounded = false;
    _moveAxis(1, velocity.y * dt, boxes, height, false);
    final floor = floorAt?.call(position.x, position.z) ?? 0;
    if (velocity.y <= 0 &&
        (position.y <= floor ||
            (onGround &&
                floor - position.y > -stepHeight &&
                canOccupy(boxes, height, at: position.clone()..y = floor)))) {
      position.y = floor;
      velocity.y = 0;
      grounded = true;
    } else if (velocity.y <= 0 &&
        !grounded &&
        !canOccupy(
          boxes,
          height,
          at: position.clone()..y = position.y - 0.002,
        )) {
      velocity.y = 0;
      grounded = true;
    }
  }

  void _moveAxis(
    int axis,
    double distance,
    Iterable<CollisionBox> boxes,
    double height,
    bool allowStep, {
    bool Function(Vector3 from, Vector3 to)? terrainAllows,
  }) {
    if (distance == 0) return;
    final count = (distance.abs() / (radius * .5)).ceil();
    for (var i = 0; i < count; i++) {
      final increment = distance / count;
      if (terrainAllows != null) {
        final candidate = position.clone()..[axis] += increment;
        if (!terrainAllows(position, candidate)) {
          velocity[axis] = 0;
          break;
        }
      }
      position[axis] += increment;
      for (final box in boxes) {
        if (!_overlaps(position, height, box)) continue;
        final low = box.min, high = box.max;
        if (axis != 1 && allowStep && velocity.y <= 0) {
          final rise = high.y - position.y;
          final stepped = position.clone()..y = high.y;
          if (rise > 0 &&
              rise <= stepHeight &&
              canOccupy(boxes, height, at: stepped)) {
            position.y = high.y;
            continue;
          }
        }
        if (axis == 1) {
          position.y = increment > 0 ? low.y - height : high.y;
          if (increment < 0) grounded = true;
        } else {
          position[axis] = increment > 0
              ? low[axis] - radius
              : high[axis] + radius;
        }
        velocity[axis] = 0;
      }
      if (velocity[axis] == 0) break;
    }
  }

  /// Source-style ground friction and acceleration along the wish direction.
  void accelerate(
    Vector3 wish,
    double speed,
    double dt, {
    double groundAcceleration = 12,
    double airAcceleration = 1.5,
    double friction = 7,
    double stopSpeed = 2,
    double airSpeedCap = 1.1,
  }) {
    final magnitude = wish.length.clamp(0.0, 1.0);
    if (grounded) {
      final horizontal = math.sqrt(
        velocity.x * velocity.x + velocity.z * velocity.z,
      );
      if (horizontal > 1e-8) {
        final next = math.max(
          0.0,
          horizontal - math.max(stopSpeed, horizontal) * friction * dt,
        );
        velocity.x *= next / horizontal;
        velocity.z *= next / horizontal;
      }
    }
    if (magnitude < 1e-6) return;
    final direction = wish.normalized();
    final wishSpeed = speed * magnitude;
    final projected = velocity.x * direction.x + velocity.z * direction.z;
    final available =
        (grounded ? wishSpeed : math.min(wishSpeed, airSpeedCap)) - projected;
    if (available <= 0) return;
    final acceleration = grounded ? groundAcceleration : airAcceleration;
    final amount = math.min(available, acceleration * wishSpeed * dt);
    velocity.x += direction.x * amount;
    velocity.z += direction.z * amount;
  }
}
