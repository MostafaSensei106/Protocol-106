import 'dart:math' as math;

import 'package:vector_math/vector_math.dart';

import 'kinematic_body.dart';

/// Small reusable projectile with swept substeps and damped surface bounces.
class BallisticBody {
  BallisticBody(this.position, this.velocity, {this.radius = .045});
  final Vector3 position, velocity;
  final double radius;
  int bounces = 0;
  void step(
    double dt,
    List<CollisionBox> obstacles, {
    double Function(double, double)? floorAt,
  }) {
    final steps = math.max(1, (velocity.length * dt / (radius * .7)).ceil());
    final h = dt / steps;
    for (var i = 0; i < steps; i++) {
      velocity.y -= 9.81 * h;
      for (var axis = 0; axis < 3; axis++) {
        final previous = position[axis];
        position[axis] += velocity[axis] * h;
        final floor = (floorAt?.call(position.x, position.z) ?? 0) + radius;
        var blocked = axis == 1 && position.y < floor;
        for (final box in obstacles) {
          final a = box.min, b = box.max;
          if (position.x + radius > a.x &&
              position.x - radius < b.x &&
              position.y + radius > a.y &&
              position.y - radius < b.y &&
              position.z + radius > a.z &&
              position.z - radius < b.z) {
            blocked = true;
            break;
          }
        }
        if (blocked) {
          position[axis] = axis == 1 && previous < floor ? floor : previous;
          if (velocity[axis].abs() > .35) bounces++;
          velocity[axis] *= -.36;
          for (var other = 0; other < 3; other++) {
            if (other != axis) velocity[other] *= .78;
          }
          if (velocity[axis].abs() < .15) velocity[axis] = 0;
        }
      }
    }
  }
}
