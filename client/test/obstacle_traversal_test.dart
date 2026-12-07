import 'package:flutter_test/flutter_test.dart';
import 'package:protocol106_client/features/training/game/arena_layout.dart';
import 'package:protocol106_client/features/training/game/locomotion_state.dart';
import 'package:protocol106_client/features/training/game/player_controller.dart';
import 'package:vector_math/vector_math.dart';
import 'package:protocol106_client/features/training/game/training_cubit.dart';

void main() {
  ArenaLayout arenaWith(double height, double depth) => ArenaLayout()
    ..boxes.clear()
    ..boxes.add(
      ArenaBox(
        Vector3(0, height / 2, -7.5 + depth / 2),
        Vector3(3, height, depth),
      ),
    );
  GameInput request() => GameInput()
    ..forward = 1
    ..jumpRequested = true;

  test('Space near a deep ledge mantles onto a fully supported clear top', () {
    for (final hz in [30, 60, 120]) {
      final arena = arenaWith(1.2, 2);
      final player = PlayerController();
      final input = request();
      player.step(input, arena, 1 / hz);
      expect(player.locomotion.state, LocomotionState.mantling);
      expect(input.jumpRequested, isFalse);
      var steps = 0;
      while (player.traversing && steps++ < hz) {
        player.step(input, arena, 1 / hz);
        expect(player.body.canOccupy(arena.boxes, player.bodyHeight), isTrue);
      }
      expect(player.traversing, isFalse);
      expect(player.grounded, isTrue);
      expect(player.position.y, closeTo(1.2, 1e-6));
      expect(player.position.z, inInclusiveRange(-7.18, -5.86));
      expect(player.locomotion.state, LocomotionState.landing);
    }
  });

  test('fixed simulation freezes traversal while paused and resumes without teleporting', () async {
    final game = TrainingCubit();
    game.arena.boxes
      ..clear()
      ..addAll(arenaWith(1.2, 2).boxes);
    game.start();
    game.input
      ..forward = 1
      ..jumpRequested = true;
    game.advance(.1);
    expect(game.player.traversing, isTrue);
    final before = game.player.position.clone();
    game.pause();
    game.advance(2);
    expect(game.player.position, before);
    game.start();
    game.advance(1 / 60);
    expect((game.player.position - before).length, lessThan(.2));
    for (var i = 0; i < 60; i++) {
      game.advance(1 / 60);
    }
    expect(game.player.traversing, isFalse);
    expect(game.player.position.y, closeTo(1.2, 1e-6));
    await game.close();
  });

  test('a low thin obstacle vaults to clear ground beyond its far face', () {
    final arena = arenaWith(.7, .7);
    final player = PlayerController();
    final input = request();
    player.step(input, arena, 1 / 120);
    expect(player.locomotion.state, LocomotionState.vaulting);
    for (var i = 0; i < 120 && player.traversing; i++) {
      player.step(input, arena, 1 / 120);
      expect(player.body.canOccupy(arena.boxes, player.bodyHeight), isTrue);
    }
    expect(player.position.z, greaterThan(-6.5));
    expect(player.position.y, closeTo(0, 1e-6));
    expect(player.grounded, isTrue);
  });

  test('ceiling, tall walls and narrow ledges cannot start a mantle', () {
    for (final obstacle in ['ceiling', 'tall', 'narrow']) {
      final arena = arenaWith(obstacle == 'tall' ? 2.3 : 1.2, 2);
      if (obstacle == 'ceiling') {
        arena.boxes.add(ArenaBox(Vector3(0, 2.5, -7), Vector3(3, .2, 4)));
      }
      if (obstacle == 'narrow') {
        arena.boxes[0] = ArenaBox(Vector3(0, .6, -6.5), Vector3(.4, 1.2, 2));
      }
      final player = PlayerController();
      player.step(request(), arena, 1 / 120);
      expect(player.traversing, isFalse, reason: obstacle);
      expect(player.body.canOccupy(arena.boxes, player.bodyHeight), isTrue);
    }
  });

  test(
    'new blockers stop an active path before the capsule intersects them',
    () {
      final arena = arenaWith(1.2, 2);
      final player = PlayerController();
      final input = request();
      player.step(input, arena, 1 / 120);
      arena.boxes.add(ArenaBox(Vector3(0, 2, -7.3), Vector3(2, 2, .02)));
      for (var i = 0; i < 100 && player.traversing; i++) {
        player.step(input, arena, 1 / 120);
      }
      expect(player.traversing, isFalse);
      expect(player.locomotion.state, LocomotionState.falling);
      expect(player.body.canOccupy(arena.boxes, player.bodyHeight), isTrue);
    },
  );

  test('crouch cancels traversal; reset cancels and restores idle; plain jumps still work', () {
    final arena = arenaWith(1.2, 2);
    final player = PlayerController();
    final input = request();
    player.step(input, arena, 1 / 120);
    expect(player.traversing, isTrue);
    input.crouch = true;
    player.step(input, arena, 1 / 120);
    expect(player.traversing, isFalse);
    expect(player.grounded, isFalse);
    expect(player.body.canOccupy(arena.boxes, player.bodyHeight), isTrue);
    player.reset();
    expect(player.locomotion.state, LocomotionState.idle);
    player.step(request(), arena, 1 / 120);
    expect(player.traversing, isTrue);
    player.reset();
    expect(player.traversing, isFalse);
    arena.boxes.clear();
    player.step(request(), arena, 1 / 120);
    expect(player.locomotion.state, LocomotionState.jumping);
    expect(player.velocity.y, greaterThan(0));
  });
}
