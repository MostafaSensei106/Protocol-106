import 'dart:math' as math;

import 'package:vector_math/vector_math.dart';

import 'arena_layout.dart';

class GameInput {
  double forward = 0, strafe = 0;
  bool sprint = false,
      aiming = false,
      firing = false,
      jumpRequested = false,
      slideRequested = false;
  void setMouseButtons(int buttons) {
    firing = buttons & 1 != 0;
    aiming = buttons & 2 != 0;
  }

  void clear() {
    forward = 0;
    strafe = 0;
    sprint = false;
    aiming = false;
    firing = false;
    jumpRequested = false;
    slideRequested = false;
  }
}

class PlayerController {
  static const radius = 0.32, height = 1.75, eyeHeight = 1.58;
  final position = Vector3(0, 0, -8);
  final velocity = Vector3.zero();
  double yaw = 0, pitch = 0;
  bool grounded = true;
  double _coyoteTime = 0, _jumpBuffer = 0;
  double slideRemaining = 0, _slideCooldown = 0, _eyeHeight = eyeHeight;
  bool get sliding => slideRemaining > 0;
  double get bodyHeight => sliding ? 1.0 : height;

  Vector3 get forward => Vector3(
    math.sin(yaw) * math.cos(pitch),
    math.sin(pitch),
    math.cos(yaw) * math.cos(pitch),
  );
  Vector3 get right => Vector3(math.cos(yaw), 0, -math.sin(yaw));
  Vector3 get eye => position + Vector3(0, _eyeHeight, 0);
  double get horizontalSpeed =>
      math.sqrt(velocity.x * velocity.x + velocity.z * velocity.z);

  void look(double dx, double dy, double sensitivity, {bool invertY = false}) {
    yaw = (yaw + dx * sensitivity) % (math.pi * 2);
    pitch = (pitch + dy * sensitivity * (invertY ? 1 : -1)).clamp(-1.45, 1.45);
  }

  void step(GameInput input, ArenaLayout arena, double dt) {
    final groundForward = Vector3(math.sin(yaw), 0, math.cos(yaw));
    final wish = groundForward * input.forward + right * input.strafe;
    if (wish.length2 > 1) wish.normalize();
    slideRemaining = math.max(0, slideRemaining - dt);
    _slideCooldown = math.max(0, _slideCooldown - dt);
    if (input.slideRequested &&
        grounded &&
        horizontalSpeed > 3.5 &&
        _slideCooldown == 0) {
      slideRemaining = 0.8;
      _slideCooldown = 1.35;
      final direction = Vector3(velocity.x, 0, velocity.z).normalized();
      velocity.x = direction.x * 9;
      velocity.z = direction.z * 9;
    }
    input.slideRequested = false;
    _eyeHeight +=
        ((sliding ? 0.82 : eyeHeight) - _eyeHeight) * (1 - math.exp(-16 * dt));
    if (sliding) {
      final drag = math.exp(-1.15 * dt);
      velocity.x *= drag;
      velocity.z *= drag;
    } else {
      final speed = input.aiming
          ? 2.6
          : input.sprint
          ? 7.0
          : 4.6;
      final blend = 1 - math.exp(-(grounded ? 18 : 6) * dt);
      velocity.x += (wish.x * speed - velocity.x) * blend;
      velocity.z += (wish.z * speed - velocity.z) * blend;
    }
    _coyoteTime = grounded ? 0.1 : math.max(0, _coyoteTime - dt);
    _jumpBuffer = input.jumpRequested ? 0.12 : math.max(0, _jumpBuffer - dt);
    input.jumpRequested = false;
    if (_jumpBuffer > 0 && _coyoteTime > 0) {
      velocity.y = 7.2;
      slideRemaining = 0;
      grounded = false;
      _jumpBuffer = 0;
      _coyoteTime = 0;
    }
    velocity.y -= 20 * dt;
    _moveAxis(0, velocity.x * dt, arena);
    _moveAxis(2, velocity.z * dt, arena);
    grounded = false;
    _moveAxis(1, velocity.y * dt, arena);
    if (position.y <= 0) {
      position.y = 0;
      velocity.y = 0;
      grounded = true;
    }
    if (position.y > ArenaLayout.ceiling - bodyHeight) {
      position.y = ArenaLayout.ceiling - bodyHeight;
      velocity.y = math.min(0, velocity.y);
    }
  }

  void _moveAxis(int axis, double distance, ArenaLayout arena) {
    if (distance == 0) return;
    position[axis] += distance;
    for (final box in arena.boxes) {
      final low = box.min, high = box.max;
      if (position.x + radius <= low.x + 1e-4 ||
          position.x - radius >= high.x - 1e-4 ||
          position.z + radius <= low.z + 1e-4 ||
          position.z - radius >= high.z - 1e-4 ||
          position.y + bodyHeight <= low.y + 1e-6 ||
          position.y >= high.y - 1e-6) {
        continue;
      }
      if (axis == 1) {
        position.y = distance > 0 ? low.y - bodyHeight : high.y;
        if (distance < 0) grounded = true;
      } else {
        position[axis] = distance > 0
            ? low[axis] - radius
            : high[axis] + radius;
      }
      velocity[axis] = 0;
    }
  }

  void reset() {
    position.setValues(0, 0, -8);
    velocity.setZero();
    yaw = 0;
    pitch = 0;
    grounded = true;
    _coyoteTime = 0;
    _jumpBuffer = 0;
    slideRemaining = 0;
    _slideCooldown = 0;
    _eyeHeight = eyeHeight;
  }
}
