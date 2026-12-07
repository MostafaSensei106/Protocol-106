import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:protocol106_client/core/physics/kinematic_body.dart';
import 'package:protocol106_client/features/training/game/arena_layout.dart';
import 'package:protocol106_client/features/training/game/locomotion_state.dart';
import 'package:protocol106_client/features/training/game/movement_config.dart';
import 'package:protocol106_client/features/training/game/player_controller.dart';
import 'package:protocol106_client/features/training/game/terrain_layout.dart';
import 'package:vector_math/vector_math.dart';

void main() {
  test(
    'motor consumes tuning without changing defaults or input ownership',
    () {
      final arena = ArenaLayout()..boxes.clear();
      final normal = PlayerController();
      final slow = PlayerController(config: const MovementConfig(walkSpeed: 2));
      final input = GameInput()..forward = 1;
      for (var i = 0; i < 120; i++) {
        normal.step(input, arena, 1 / 120);
        slow.step(input, arena, 1 / 120);
      }
      expect(normal.horizontalSpeed, closeTo(4.6, .01));
      expect(slow.horizontalSpeed, closeTo(2, .01));
      expect(normal.position.z, greaterThan(slow.position.z));
      expect(input.forward, 1);
      expect(normal.locomotion.state, LocomotionState.walking);
    },
  );

  test(
    'locomotion resolves collision feedback and resets independently of combat',
    () {
      final arena = ArenaLayout()..boxes.clear();
      final player = PlayerController();
      final input = GameInput()
        ..forward = 1
        ..sprint = true;
      for (var i = 0; i < 90; i++) {
        player.step(input, arena, 1 / 120);
      }
      expect(player.locomotion.state, LocomotionState.sprinting);
      input.slideRequested = true;
      player.step(input, arena, 1 / 120);
      expect(player.locomotion.state, LocomotionState.sliding);
      expect(player.sprinting, isFalse);
      input.aiming = true;
      input.firing = true;
      player.step(input, arena, 1 / 120);
      expect(player.sliding, isFalse);
      expect(input.aiming, isTrue);
      expect(input.firing, isTrue);
      input.jumpRequested = true;
      player.step(input, arena, 1 / 120);
      expect(player.locomotion.state, LocomotionState.jumping);
      expect(player.locomotion.domain, LocomotionDomain.airborne);
      var landed = false, fell = false;
      for (var i = 0; i < 180; i++) {
        player.step(input, arena, 1 / 120);
        fell |= player.locomotion.state == LocomotionState.falling;
        landed |= player.locomotion.state == LocomotionState.landing;
      }
      expect(fell, isTrue);
      expect(landed, isTrue);
      player.reset();
      expect(player.locomotion.state, LocomotionState.idle);
    },
  );

  test('ground normals match both triangles used by the rendered terrain', () {
    final terrain = TerrainLayout();
    for (final point in [
      Vector2(-29.7, 20.1),
      Vector2(37.2, -21.1),
      Vector2(-20.8, -8.6),
    ]) {
      const epsilon = .00001;
      final normal = terrain.normal(point.x, point.y);
      final dx =
          (terrain.height(point.x + epsilon, point.y) -
              terrain.height(point.x, point.y)) /
          epsilon;
      final dz =
          (terrain.height(point.x, point.y + epsilon) -
              terrain.height(point.x, point.y)) /
          epsilon;
      expect(normal.dot(Vector3(1, dx, 0)), closeTo(0, 1e-6));
      expect(normal.dot(Vector3(0, dz, 1)), closeTo(0, 1e-6));
      expect(normal.length, closeTo(1, 1e-6));
    }
    expect(TerrainLayout.flat(3).normal(22, -8), Vector3(0, 1, 0));
  });

  test('slope limit rejects steep uphill motion but keeps downhill and contour travel', () {
    for (final degrees in [25, 65]) {
      final gradient = math.tan(degrees * math.pi / 180);
      final body = KinematicBody(radius: .32, standingHeight: 1.75);
      final normal = Vector3(-gradient, 1, 0).normalized();
      void move() => body.move(
        [],
        1.75,
        1 / 120,
        floorAt: (x, z) => x * gradient,
        floorNormalAt: (x, z) => normal,
        maxSlopeRadians: 50 * math.pi / 180,
      );
      for (var i = 0; i < 60; i++) {
        body.velocity.setValues(2, -20 / 120, 1);
        move();
      }
      expect(body.position.z, closeTo(.5, .01));
      if (degrees < 50) {
        expect(body.position.x, greaterThan(.9));
      } else {
        expect(body.position.x, closeTo(0, 1e-6));
        body.velocity.setValues(-1, -20 / 120, 0);
        move();
        expect(body.position.x, lessThan(0));
      }
    }
  });
}
