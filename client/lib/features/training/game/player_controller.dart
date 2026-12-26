import 'dart:math' as math;

import 'package:vector_math/vector_math.dart';

import 'arena_layout.dart';
import 'facility_layout.dart';
import 'movement_config.dart';
import 'locomotion_state.dart';
import 'obstacle_traversal.dart';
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
  bool fireRequested = false;
  void setFire(bool pressed) {
    if (pressed && !firing) fireRequested = true;
    firing = pressed;
  }

  void setMouseButtons(int buttons) {
    setFire(buttons & 1 != 0);
    aiming = buttons & 2 != 0;
  }

  void clear() {
    forward = 0;
    strafe = 0;
    sprint = false;
    crouch = false;
    aiming = false;
    firing = false;
    fireRequested = false;
    jumpRequested = false;
    slideRequested = false;
  }
}

class PlayerController {
  static const radius = 0.32, height = 1.75, eyeHeight = 1.58;
  PlayerController({
    this.config = const MovementConfig(),
    TraversalConfig traversalConfig = const TraversalConfig(),
  }) : traversal = ObstacleTraversal(config: traversalConfig) {
    body.stepHeight = config.stepHeight;
  }
  final MovementConfig config;
  final locomotion = LocomotionMachine();
  final ObstacleTraversal traversal;
  bool get traversing => traversal.active;
  final body = KinematicBody(
    radius: radius,
    standingHeight: height,
    spawn: FacilityLayout.spawn,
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
  double get bodyHeight => sliding || crouching ? config.crouchHeight : height;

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
    final direction = Vector3(math.sin(yaw), 0, math.cos(yaw));
    if (!traversing &&
        grounded &&
        input.jumpRequested &&
        input.forward > .1 &&
        !input.crouch &&
        !crouching &&
        !sliding &&
        !input.aiming) {
      traversal.tryStart(
        body: body,
        forward: direction,
        boxes: arena.boxes,
        height: height,
        min: arena.min,
        max: arena.max,
        floorAt: arena.terrain.height,
      );
    }
    if (traversing) {
      final kind = traversal.plan!.kind;
      input.jumpRequested = input.slideRequested = false;
      sprinting = crouching = false;
      _jumpBuffer = _coyoteTime = 0;
      slideRemaining = 0;
      _eyeHeight +=
          (eyeHeight - _eyeHeight) * (1 - math.exp(-config.eyeResponse * dt));
      _stepSmoothY *= math.exp(-22 * dt);
      if (input.crouch || input.forward < -.1) {
        traversal.cancel();
        velocity.setZero();
        grounded = false;
      } else {
        traversal.step(
          body,
          height,
          arena.boxes,
          arena.min,
          arena.max,
          arena.terrain.height,
          dt,
        );
      }
      locomotion.traverse(kind, active: traversing, grounded: grounded);
      return;
    }
    crouching = input.crouch || ((crouching || sliding) && !_canStand(arena));
    sprinting =
        input.sprint &&
        input.forward > 0.1 &&
        !input.aiming &&
        !input.firing &&
        !input.fireRequested &&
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
        horizontalSpeed > config.slideMinSpeed &&
        _slideCooldown == 0) {
      slideRemaining = config.slideDuration;
      _slideCooldown = config.slideCooldown;
      final direction = Vector3(velocity.x, 0, velocity.z).normalized();
      velocity.x = direction.x * config.slideSpeed;
      velocity.z = direction.z * config.slideSpeed;
    }
    input.slideRequested = false;

    _eyeHeight +=
        ((sliding || crouching ? config.crouchEyeHeight : eyeHeight) -
            _eyeHeight) *
        (1 - math.exp(-config.eyeResponse * dt));

    if (sliding) {
      final drag = math.exp(-config.slideDrag * dt);
      velocity.x *= drag;
      velocity.z *= drag;
    } else {
      final speed = crouching
          ? config.crouchSpeed
          : input.aiming
          ? config.aimSpeed
          : sprinting
          ? config.sprintSpeed
          : config.walkSpeed;
      body.accelerate(
        wish,
        speed,
        dt,
        groundAcceleration: config.groundAcceleration,
        airAcceleration: config.airAcceleration,
        friction: config.groundFriction,
        stopSpeed: config.stopSpeed,
        airSpeedCap: config.airSpeedCap,
      );
    }

    _coyoteTime = grounded
        ? config.coyoteSeconds
        : math.max(0, _coyoteTime - dt);
    _jumpBuffer = input.jumpRequested
        ? config.jumpBufferSeconds
        : math.max(0, _jumpBuffer - dt);
    input.jumpRequested = false;
    if (_jumpBuffer > 0 && _coyoteTime > 0 && _canStand(arena)) {
      velocity.y = config.jumpSpeed;
      slideRemaining = 0;
      crouching = false;
      grounded = false;
      _jumpBuffer = 0;
      _coyoteTime = 0;
    }

    velocity.y -= config.gravity * dt;
    final prevY = position.y;
    final wasGrounded = grounded;
    body.move(
      arena.boxes,
      bodyHeight,
      dt,
      floorAt: arena.terrain.height,
      floorNormalAt: arena.terrain.normal,
      maxSlopeRadians: config.maxSlopeDegrees * math.pi / 180,
    );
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
    // A slide and a sprint are mutually exclusive movement states.
    if (sliding) sprinting = false;
    locomotion.resolve(
      grounded: grounded,
      wasGrounded: wasGrounded,
      crouching: crouching,
      sliding: sliding,
      sprinting: sprinting,
      speed: horizontalSpeed,
      verticalSpeed: velocity.y,
    );
  }

  bool _canStand(ArenaLayout arena) => body.canOccupy(arena.boxes, height);

  void reset({Vector3? spawn, double spawnYaw = 0}) {
    position.setFrom(spawn ?? FacilityLayout.spawn);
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
    locomotion.reset();
    traversal.cancel();
  }
}
