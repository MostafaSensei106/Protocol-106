import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:vector_math/vector_math.dart';
import 'package:protocol106_client/core/audio/game_audio.dart';
import 'package:protocol106_client/core/physics/ballistic_body.dart';
import 'package:protocol106_client/features/training/game/arena_layout.dart';
import 'package:protocol106_client/features/training/game/player_controller.dart';
import 'package:protocol106_client/features/training/game/reload_motion.dart';
import 'package:protocol106_client/features/training/game/terrain_layout.dart';
import 'package:protocol106_client/features/training/game/training_cubit.dart';
import 'package:protocol106_client/features/training/game/training_grenade.dart';
import 'package:protocol106_client/features/training/game/weapon_feedback.dart';
import 'package:protocol106_client/features/training/game/weapon_state.dart';

void main() {
  test(
    'Hills and riverbed have physical height and keep firing lanes level',
    () {
      final terrain = TerrainLayout();
      expect(terrain.height(0, 20), closeTo(0, 1e-6));
      expect(terrain.height(-31, 19), greaterThan(5));
      expect(terrain.height(terrain.riverX(8), 8), lessThan(-.5));
      final arena = ArenaLayout();
      final player = PlayerController()
        ..position.setValues(-32, terrain.height(-32, 0), 0);
      final input = GameInput()..forward = 1;
      for (var i = 0; i < 400; i++) {
        player.step(input, arena, 1 / 120);
        expect(
          player.position.y,
          greaterThanOrEqualTo(
            terrain.height(player.position.x, player.position.z) - 1e-5,
          ),
        );
      }
      expect(player.position.z, greaterThan(10));
      expect(player.position.y, greaterThan(3));
    },
  );
  test(
    'Casings and grenades bounce on terrain and cannot cross thin cover',
    () {
      final body = BallisticBody(Vector3(0, 2, 0), Vector3(0, 0, 20));
      final wall = ArenaBox(Vector3(0, 1, 1), Vector3(3, 2, .1));
      for (var i = 0; i < 240; i++) {
        body.step(1 / 120, [wall], floorAt: (_, _) => -.4);
      }
      expect(body.position.z, lessThan(.95));
      expect(body.position.y, greaterThanOrEqualTo(-.4 + body.radius - 1e-5));
      expect(body.bounces, greaterThan(0));
    },
  );
  test('Flash respects facing, distance and solid cover', () {
    final eye = Vector3(0, 1.58, 0),
        front = Vector3(0, 0, 1),
        burst = Vector3(0, 1, 5);
    expect(flashExposure(eye, front, burst, []), greaterThan(.6));
    expect(flashExposure(eye, -front, burst, []), lessThan(.1));
    expect(
      flashExposure(eye, front, burst, [
        ArenaBox(Vector3(0, 1.5, 2), Vector3(3, 3, .2)),
      ]),
      0,
    );
    expect(flashExposure(eye, front, Vector3(0, 1, 40), []), 0);
  });
  test(
    'Grenade stock, fuse and smoke pause with the training simulation',
    () async {
      final game = TrainingCubit();
      addTearDown(game.close);
      game.start();
      game.throwGrenade(GrenadeType.smoke);
      game.throwGrenade(GrenadeType.flash);
      expect(game.smokeCount, 1);
      expect(game.flashCount, 2);
      game.pause();
      game.advance(10);
      expect(game.grenades.single.age, 0);
      game.start();
      for (var i = 0; i < 240; i++) {
        game.advance(1 / 120);
      }
      expect(game.grenades.single.detonated, isFalse);
      for (var i = 0; i < 60; i++) {
        game.advance(1 / 120);
      }
      expect(game.grenades.single.detonated, isTrue);
      for (var i = 0; i < 1700; i++) {
        game.advance(1 / 120);
      }
      expect(game.grenades, isEmpty);
      expect(game.smokeCount, 2);
    },
  );
  test(
    'Head and body hits produce damage and positive score feedback',
    () async {
      for (final head in [false, true]) {
        final game = TrainingCubit();
        game.start();
        final target = game.targets.first;
        final at = target.position + Vector3(0, head ? .43 : 0, 0);
        game.player.pitch = math.atan2(
          at.y - game.player.eye.y,
          at.z - game.player.eye.z,
        );
        game.input.firing = true;
        game.advance(1 / 120);
        game.input.firing = false;
        game.advance(.08);
        expect(game.state.lastDamage, head ? 68 : 34);
        expect(game.state.scoreAward, head ? 25 : 10);
        expect(game.state.headshot, head);
        expect(game.state.combatTextTime, greaterThan(0));
        await game.close();
      }
    },
  );
  test('Recoil returns smoothly and converges across render rates', () {
    final results = <double>[];
    for (final rate in [30, 60, 144]) {
      final feedback = WeaponFeedback()..fire(WeaponType.rifle, 1, false);
      for (var i = 0; i < rate / 2; i++) {
        feedback.step(1 / rate);
      }
      results.add(feedback.pitch.value);
      expect(feedback.pitch.value.abs(), lessThan(.001));
    }
    expect(results.last, closeTo(results.first, 1e-6));
  });
  test('Reload pose returns to the grip without a discontinuity', () {
    for (final type in WeaponType.values) {
      final start = ReloadMotion.sample(0, type),
          end = ReloadMotion.sample(1, type);
      expect(start.lower, 0);
      expect(end.lower, 0);
      expect(end.roll, 0);
      var previous = start;
      for (var i = 1; i <= 120; i++) {
        final next = ReloadMotion.sample(i / 120, type);
        expect((next.roll - previous.roll).abs(), lessThan(.04));
        previous = next;
      }
    }
  });
  test(
    'Throwing flash or smoke plays pinpull and CS:S Fire in the hole callout',
    () {
      final game = TrainingCubit();
      addTearDown(game.close);
      final sounds = <SoundCue>[];
      game.onSound = sounds.add;
      game.start();
      game.throwGrenade(GrenadeType.flash);
      expect(sounds, [SoundCue.grenadeThrow, SoundCue.fireInTheHole]);
      sounds.clear();
      for (var i = 0; i < 100; i++) {
        game.advance(1 / 120);
      }
      game.throwGrenade(GrenadeType.smoke);
      expect(sounds, [SoundCue.grenadeThrow, SoundCue.fireInTheHole]);
    },
  );
  test(
    'Recoil drives camera and weapon shake springs and interpolates cleanly',
    () {
      final feedback = WeaponFeedback()..fire(WeaponType.carbine, 1, false);
      feedback.step(1 / 120);
      expect(feedback.pitch.value, greaterThan(0));
      expect(feedback.weaponPitch.value, greaterThan(0));
      expect(feedback.kick.value, greaterThan(0));
      expect(feedback.fovKick.value, greaterThan(0));
      final mid = feedback.pitch.at(0.5);
      expect(
        mid,
        closeTo((feedback.pitch.prevValue + feedback.pitch.value) * 0.5, 1e-9),
      );
      for (var i = 0; i < 120; i++) {
        feedback.step(1 / 120);
      }
      expect(feedback.weaponPitch.value.abs(), lessThan(.001));
      expect(feedback.kick.value.abs(), lessThan(.001));
    },
  );
}
