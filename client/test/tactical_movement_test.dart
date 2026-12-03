import 'package:flutter_test/flutter_test.dart';
import 'package:protocol106_client/features/training/game/arena_layout.dart';
import 'package:protocol106_client/features/training/game/player_controller.dart';
import 'package:vector_math/vector_math.dart';

void main() {
  test('ADS sensitivity applies once, including the first mouse event', () {
    final player = PlayerController();
    player.look(100, 0, .0025, aiming: true);
    expect(player.yaw, closeTo(.1875, 1e-8));
    player.look(double.nan, 0, .0025);
    expect(player.yaw.isFinite, isTrue);
  });

  test(
    'Raw look applies immediately and conserves motion at every frame rate',
    () {
      for (final frames in [30, 60, 144]) {
        final player = PlayerController();
        for (var i = 0; i < frames; i++) {
          player.look(4000 / frames, 0, .0025);
        }
        expect(player.yaw, closeTo(10, 1e-6));
        player.look(100, 0, .0025);
        expect(player.yaw, closeTo(10.25, 1e-6));
      }
    },
  );

  test('Sprint requires forward input and yields to ADS and firing', () {
    final player = PlayerController(), arena = ArenaLayout();
    final input = GameInput()..sprint = true;
    for (final forward in [-1.0, 0.0]) {
      input.forward = forward;
      player.step(input, arena, 1 / 120);
      expect(player.sprinting, isFalse);
    }
    input.forward = 1;
    player.step(input, arena, 1 / 120);
    expect(player.sprinting, isTrue);
    input.aiming = true;
    player.step(input, arena, 1 / 120);
    expect(player.sprinting, isFalse);
    input.aiming = false;
    input.firing = true;
    player.step(input, arena, 1 / 120);
    expect(player.sprinting, isFalse);
  });

  test('Crouch cannot expand or jump into low cover and stands when clear', () {
    final player = PlayerController(), arena = ArenaLayout();
    arena.boxes.add(ArenaBox(Vector3(0, 1.5, -8), Vector3(2, .4, 2)));
    final input = GameInput()..crouch = true;
    for (var i = 0; i < 60; i++) {
      player.step(input, arena, 1 / 120);
    }
    expect(player.bodyHeight, 1);
    expect(player.eye.y, lessThan(.85));
    input.crouch = false;
    input.jumpRequested = true;
    player.step(input, arena, 1 / 120);
    expect(player.crouching, isTrue);
    expect(player.position.y, 0);
    player.position.x = 3;
    player.step(input, arena, 1 / 120);
    expect(player.crouching, isFalse);
    expect(player.bodyHeight, PlayerController.height);
  });

  test('Fast movement cannot tunnel through thin walls', () {
    final player = PlayerController(), arena = ArenaLayout();
    arena.boxes.add(ArenaBox(Vector3(0, 1, -7), Vector3(3, 2, .05)));
    player.velocity.z = 100;
    player.grounded = false;
    player.step(GameInput()..forward = 1, arena, .1);
    expect(
      player.position.z,
      lessThanOrEqualTo(-7.025 - PlayerController.radius),
    );
  });

  test('Slide ends in crouch when headroom is blocked', () {
    final player = PlayerController(), arena = ArenaLayout();
    final input = GameInput()
      ..forward = 1
      ..sprint = true;
    for (var i = 0; i < 60; i++) {
      player.step(input, arena, 1 / 120);
    }
    input.slideRequested = true;
    player.step(input, arena, 1 / 120);
    expect(player.sliding, isTrue);
    player.position.setValues(0, 0, -8);
    player.velocity.setZero();
    arena.boxes.add(ArenaBox(Vector3(0, 1.5, -8), Vector3(3, .4, 3)));
    input.clear();
    for (var i = 0; i < 110; i++) {
      player.step(input, arena, 1 / 120);
    }
    expect(player.sliding, isFalse);
    expect(player.crouching, isTrue);
    expect(player.bodyHeight, 1);
  });
}
