import 'dart:math' as math;

import 'package:vector_math/vector_math.dart';

import 'arena_layout.dart';
import '../../../core/physics/kinematic_body.dart';
import '../../../core/input/fps_mouse_look.dart';

class GameInput {
  double forward = 0, strafe = 0;
  bool sprint = false,
      crouch = false,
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
    crouch = false;
    aiming = false;
    firing = false;
    jumpRequested = false;
    slideRequested = false;
  }
}

class PlayerController {
  static const radius = 0.32, height = 1.75, eyeHeight = 1.58;
  final body = KinematicBody(
    radius: radius,
    standingHeight: height,
    spawn: Vector3(0, 0, -8),
  );
  Vector3 get position => body.position;
  Vector3 get velocity => body.velocity;
  bool get grounded => body.grounded;
  set grounded(bool value) => body.grounded = value;

  final mouse = FpsMouseLook();
  double get yaw => mouse.yaw;
  set yaw(double value) => mouse.yaw = value;
  double get pitch => mouse.pitch;
  set pitch(double value) => mouse.pitch = value;

  bool _isAiming = false;
  bool crouching = false, sprinting = false;
  double _coyoteTime = 0, _jumpBuffer = 0;
  double slideRemaining = 0, _slideCooldown = 0, _eyeHeight = eyeHeight;
  double _stepSmoothY = 0;

  bool get sliding => slideRemaining > 0;
  double get bodyHeight => sliding || crouching ? 1.0 : height;

  Vector3 get forward => Vector3(
    math.sin(yaw) * math.cos(pitch),
    math.sin(pitch),
    math.cos(yaw) * math.cos(pitch),
  );
  Vector3 get right => Vector3(math.cos(yaw), 0, -math.sin(yaw));
  Vector3 get eye => position + Vector3(0, _eyeHeight + _stepSmoothY, 0);
  double get horizontalSpeed =>
      math.sqrt(velocity.x * velocity.x + velocity.z * velocity.z);

  void look(
    double dx,
    double dy,
    double sensitivity, {
    bool invertY = false,
    double adsMultiplier = .75,
    bool? aiming,
    double? aimBlend,
  }) {
    final blend = (aimBlend ?? ((aiming ?? _isAiming) ? 1.0 : 0.0)).clamp(
      0.0,
      1.0,
    );
    final aimScale = 1.0 - (1.0 - adsMultiplier) * blend;
    mouse.apply(dx, dy, sensitivity, invertY: invertY, aimScale: aimScale);
  }

  void step(GameInput input, ArenaLayout arena, double dt) {
    _isAiming = input.aiming;
    if (dt <= 0 || !dt.isFinite) return;
    dt = math.min(dt, 0.1);
    crouching = input.crouch || ((crouching || sliding) && !_canStand(arena));
    sprinting =
        input.sprint &&
        input.forward > 0.1 &&
        !input.aiming &&
        !input.firing &&
        !crouching;

    final groundForward = Vector3(math.sin(yaw), 0, math.cos(yaw));
    final wish = groundForward * input.forward + right * input.strafe;
    if (wish.length2 > 1) wish.normalize();

    slideRemaining = math.max(0, slideRemaining - dt);
    if (input.aiming || input.forward < -0.1) slideRemaining = 0;
    _slideCooldown = math.max(0, _slideCooldown - dt);
    if (input.slideRequested &&
        grounded &&
        sprinting &&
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
        ((sliding || crouching ? 0.82 : eyeHeight) - _eyeHeight) *
        (1 - math.exp(-16 * dt));

    if (sliding) {
      final drag = math.exp(-1.15 * dt);
      velocity.x *= drag;
      velocity.z *= drag;
    } else {
      final speed = crouching
          ? 1.9
          : input.aiming
          ? 2.6
          : sprinting
          ? 7.0
          : 4.6;
      body.accelerate(wish, speed, dt);
    }

    _coyoteTime = grounded ? 0.1 : math.max(0, _coyoteTime - dt);
    _jumpBuffer = input.jumpRequested ? 0.12 : math.max(0, _jumpBuffer - dt);
    input.jumpRequested = false;
    if (_jumpBuffer > 0 && _coyoteTime > 0 && _canStand(arena)) {
      velocity.y = 7.2;
      slideRemaining = 0;
      crouching = false;
      grounded = false;
      _jumpBuffer = 0;
      _coyoteTime = 0;
    }

    velocity.y -= 20 * dt;
    final prevY = position.y;
    final wasGrounded = grounded;
    body.move(arena.boxes, bodyHeight, dt, floorAt: arena.terrain.height);
    if (wasGrounded && grounded) {
      final dy = position.y - prevY;
      if (dy.abs() > 0.015 && dy.abs() <= 0.35) {
        _stepSmoothY = (_stepSmoothY - dy).clamp(-0.35, 0.35);
      }
    }
    _stepSmoothY *= math.exp(-22 * dt);
    // A forest perimeter prevents leaving the authored ground without walls.
    position.x = position.x.clamp(arena.min.x, arena.max.x);
    position.z = position.z.clamp(arena.min.z, arena.max.z);
  }

  bool _canStand(ArenaLayout arena) => body.canOccupy(arena.boxes, height);

  void reset({Vector3? spawn, double spawnYaw = 0}) {
    position.setFrom(spawn ?? Vector3(0, 0, -8));
    velocity.setZero();
    mouse.reset();
    yaw = spawnYaw;
    mouse.stepVisual(0, smooth: false);
    grounded = true;
    _isAiming = false;
    crouching = false;
    sprinting = false;
    _coyoteTime = 0;
    _jumpBuffer = 0;
    slideRemaining = 0;
    _slideCooldown = 0;
    _eyeHeight = eyeHeight;
    _stepSmoothY = 0;
  }
}
