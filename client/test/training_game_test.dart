import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:vector_math/vector_math.dart';
import 'package:protocol106_client/features/training/game/arena_layout.dart';
import 'package:protocol106_client/features/training/game/player_controller.dart';
import 'package:protocol106_client/features/training/game/training_cubit.dart';
import 'package:protocol106_client/features/training/game/weapon_state.dart';

void main() {
  test('W moves forward and D strafes screen-right for each yaw', () {
    for (final yaw in [0.0, math.pi / 2, math.pi, math.pi * 1.5]) {
      final p = PlayerController()..yaw = yaw;
      final start = p.position.clone();
      final expected = p.right;
      for (var i = 0; i < 30; i++) {
        p.step(GameInput()..strafe = 1, ArenaLayout(), 1 / 120);
      }
      expect((p.position - start).dot(expected), greaterThan(0.5));
    }
  });
  test('Diagonal movement stays within the walk speed', () {
    final p = PlayerController(),
        input = GameInput()
          ..forward = 1
          ..strafe = 1;
    for (var i = 0; i < 120; i++) {
      p.step(input, ArenaLayout(), 1 / 120);
    }
    expect(p.horizontalSpeed, lessThanOrEqualTo(4.601));
  });
  test('Jump rises and lands; holding jump does not fly', () {
    final p = PlayerController(), input = GameInput()..jumpRequested = true;
    final arena = ArenaLayout();
    p.step(input, arena, 1 / 120);
    expect(p.position.y, greaterThan(0));
    var peak = p.position.y;
    for (var i = 0; i < 240; i++) {
      p.step(input, arena, 1 / 120);
      peak = math.max(peak, p.position.y);
    }
    expect(peak, greaterThan(1));
    expect(p.position.y, 0);
    expect(p.grounded, isTrue);
  });
  test('Walls block movement and allow sliding; cover supports landing', () {
    final p = PlayerController()..position.setValues(11, 0, -8);
    final arena = ArenaLayout()
          ..boxes.add(ArenaBox(Vector3(12.2, 1.6, 0), Vector3(.4, 3.2, 30))),
        input = GameInput()
          ..strafe = 1
          ..forward = 1;
    for (var i = 0; i < 120; i++) {
      p.step(input, arena, 1 / 120);
    }
    expect(
      p.position.x,
      lessThanOrEqualTo(12 - PlayerController.radius + 1e-5),
    );
    expect(p.position.z, greaterThan(-7));
    p.position.setValues(-4, 3, 0);
    p.velocity.setZero();
    input.clear();
    for (var i = 0; i < 120; i++) {
      p.step(input, arena, 1 / 120);
    }
    expect(p.position.y, closeTo(1.4, 0.001));
    expect(p.grounded, isTrue);
  });
  test('Hitscan damages targets, scores and respawns locally', () {
    final game = TrainingCubit();
    addTearDown(game.close);
    game.start();
    game.player.pitch = math.atan2(
      game.targets.first.position.y - game.player.eye.y,
      game.targets.first.position.z - game.player.eye.z,
    );
    game.input.firing = true;
    for (var i = 0; i < 5; i++) {
      game.advance(0.1);
    }
    expect(game.hits, greaterThanOrEqualTo(3));
    expect(game.destroyed, 1);
    expect(game.score, greaterThanOrEqualTo(130));
    game.input.firing = false;
    for (var i = 0; i < 25; i++) {
      game.advance(0.1);
    }
    expect(game.targets.first.active, isTrue);
  });
  test('Cover occludes shots and paused time freezes movement and reload', () {
    final game = TrainingCubit();
    addTearDown(game.close);
    game.start();
    game.player.position.setValues(-4, 0, -4);
    game.player.pitch = 0;
    game.targets.first.position.setValues(-4, 1.58, 5);
    game.arena.boxes.add(ArenaBox(Vector3(-4, 1.5, -1), Vector3(3, 3, 1)));
    game.input.firing = true;
    game.advance(0.01);
    expect(game.hits, 0);
    game.reload();
    final remaining = game.weapon.reloadRemaining;
    game.pause();
    final pos = game.player.position.clone();
    game.advance(10);
    expect(game.player.position, pos);
    expect(game.weapon.reloadRemaining, remaining);
    expect(game.input.firing, isFalse);
  });
  test(
    'Pistol fires on fresh press; reload completes with correct magazine',
    () {
      final weapon = WeaponState()..switchTo(WeaponType.pistol);
      for (var i = 0; i < 60; i++) {
        weapon.step(1 / 120, trigger: false);
      }
      expect(weapon.step(1 / 120, trigger: true), isTrue);
      var repeats = 0;
      for (var i = 0; i < 120; i++) {
        if (weapon.step(1 / 120, trigger: true)) repeats++;
      }
      expect(repeats, 0);
      expect(weapon.ammo, 7);
      weapon.reload();
      for (var i = 0; i < 240; i++) {
        weapon.step(1 / 120, trigger: false);
      }
      expect(weapon.ammo, 8);
      expect(weapon.reloading, isFalse);
    },
  );
  test('Box ray intersection respects height', () {
    final box = ArenaBox(Vector3(0, 1, 3), Vector3(2, 2, 2));
    expect(box.rayDistance(Vector3(0, 1, 0), Vector3(0, 0, 1)), 2);
    expect(box.rayDistance(Vector3(0, 4, 0), Vector3(0, 0, 1)), isNull);
  });
  test('F swaps a nearby gun and G drops it with remaining ammunition', () {
    final game = TrainingCubit();
    addTearDown(game.close);
    game.start();
    final pickup = game.pickups.firstWhere((p) => p.type == WeaponType.smg);
    game.player.position.setValues(
      pickup.position.x + 1.4,
      0,
      pickup.position.z,
    );
    game.pickUp();
    expect(game.weapon.type, WeaponType.smg);
    expect(game.inventory.length, 2);
    expect(game.pickups.any((p) => p.type == WeaponType.rifle), isTrue);
    game.weapon.ammo = 17;
    game.drop();
    expect(game.weapon.type, WeaponType.pistol);
    expect(
      game.pickups.any((p) => p.type == WeaponType.smg && p.ammo == 17),
      isTrue,
    );
    final dropped = game.pickups.firstWhere(
      (p) => p.type == WeaponType.smg && p.ammo == 17,
    );
    game.player.position.setValues(
      dropped.position.x,
      0,
      dropped.position.z + 0.3,
    );
    game.pickUp();
    expect(game.weapon.type, WeaponType.smg);
    expect(game.weapon.ammo, 17);
  });
  test('Weapons retain ammo on switching and empty hands cannot fire', () {
    final game = TrainingCubit();
    addTearDown(game.close);
    game.start();
    game.weapon.ammo = 11;
    game.equipSlot(1);
    game.equipSlot(0);
    expect(game.weapon.ammo, 11);
    game.drop();
    game.drop();
    expect(game.weapon.type, WeaponType.unarmed);
    game.input.firing = true;
    game.advance(0.1);
    expect(game.shots, 0);
  });
}
