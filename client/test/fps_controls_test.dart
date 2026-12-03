import 'package:flutter_test/flutter_test.dart';
import 'package:vector_math/vector_math.dart';
import 'package:protocol106_client/features/training/game/player_controller.dart';
import 'package:protocol106_client/features/training/game/arena_layout.dart';
import 'package:protocol106_client/features/training/game/training_cubit.dart';
import 'package:protocol106_client/features/training/game/viewmodel_arms.dart';

void main() {
  test('Right mouse aims and left mouse fires without releasing aim', () {
    final input = GameInput();
    input.setMouseButtons(2);
    expect(input.aiming, isTrue);
    expect(input.firing, isFalse);
    input.setMouseButtons(3);
    expect(input.aiming, isTrue);
    expect(input.firing, isTrue);
    input.setMouseButtons(2);
    expect(input.aiming, isTrue);
    expect(input.firing, isFalse);
    input.setMouseButtons(0);
    expect(input.aiming, isFalse);
    expect(input.firing, isFalse);
  });
  test('Mouse turns horizontally and vertically with pitch limits', () {
    final p = PlayerController();
    p.look(100, 100, 0.0025);
    expect(p.yaw, closeTo(.25, 1e-6));
    expect(p.pitch, closeTo(-.25, 1e-6));
    p.look(0, 100000, 0.0025);
    expect(p.pitch, -1.45);
    p.look(0, -100000, 0.0025);
    expect(p.pitch, 1.45);
    p.pitch = 0;
    p.look(0, 100, .0025, invertY: true);
    expect(p.pitch, closeTo(.25, 1e-6));
  });
  test(
    'Sprint is faster; C starts a temporary momentum slide with a lower eye',
    () {
      final p = PlayerController(),
          input = GameInput()
            ..forward = 1
            ..sprint = true,
          arena = ArenaLayout();
      for (var i = 0; i < 90; i++) {
        p.step(input, arena, 1 / 120);
      }
      expect(p.horizontalSpeed, greaterThan(6.8));
      final standing = p.eye.y - p.position.y;
      input.slideRequested = true;
      p.step(input, arena, 1 / 120);
      expect(p.sliding, isTrue);
      expect(p.horizontalSpeed, greaterThan(8));
      for (var i = 0; i < 25; i++) {
        p.step(input, arena, 1 / 120);
      }
      expect(p.eye.y - p.position.y, lessThan(standing - .5));
      for (var i = 0; i < 110; i++) {
        p.step(input, arena, 1 / 120);
      }
      expect(p.sliding, isFalse);
    },
  );
  test('Slide cannot start standing still or in mid-air', () {
    final p = PlayerController(),
        input = GameInput()..slideRequested = true,
        arena = ArenaLayout();
    p.step(input, arena, 1 / 120);
    expect(p.sliding, isFalse);
    p.position.y = 2;
    p.grounded = false;
    p.velocity.z = 7;
    input.slideRequested = true;
    p.step(input, arena, 1 / 120);
    expect(p.sliding, isFalse);
  });
  test('Shooting while aiming still damages the target', () {
    final game = TrainingCubit();
    addTearDown(game.close);
    game.start();
    game.input.setMouseButtons(3);
    for (var i = 0; i < 5; i++) {
      game.advance(.1);
    }
    expect(game.hits, greaterThanOrEqualTo(3));
    expect(game.input.aiming, isTrue);
  });
  test('Arm IK preserves limb lengths and clamps unreachable targets', () {
    for (final target in [Vector3(.1, .1, .4), Vector3(0, 0, 5)]) {
      final solved = solveArm(
        Vector3.zero(),
        target,
        Vector3(0, -1, 0),
        .3,
        .28,
      );
      expect(solved.elbow.length, closeTo(.3, 1e-5));
      expect((solved.wrist - solved.elbow).length, closeTo(.28, 1e-5));
      expect(solved.wrist.length, lessThanOrEqualTo(.58001));
      expect(solved.elbow.storage.every((v) => v.isFinite), isTrue);
    }
  });
  test('Smooth look and ADS aimBlend interpolate cleanly without snapping', () {
    final p = PlayerController();
    p.look(100, 0, 0.0025, aimBlend: 0.5, adsMultiplier: 0.5);
    expect(p.yaw, closeTo(0.1875, 1e-6));
    p.mouse.stepVisual(1 / 60, smooth: true);
    expect(p.mouse.visualYaw, greaterThan(0));
    expect(p.mouse.visualYaw, lessThan(p.yaw));
    for (var i = 0; i < 20; i++) {
      p.mouse.stepVisual(1 / 60, smooth: true);
    }
    expect(p.mouse.visualYaw, closeTo(p.yaw, 1e-4));
    p.mouse.stepVisual(1 / 60, smooth: false);
    expect(p.mouse.visualYaw, p.yaw);
  });
  test('Curb step-up smooths vertical camera eye transition', () {
    final p = PlayerController()..position.setValues(0, 0, 0);
    final arena = ArenaLayout()
      ..boxes.add(ArenaBox(Vector3(0, 0.1, 2.5), Vector3(2, 0.2, 4.0)));
    final input = GameInput()..forward = 1;
    var maxStepJump = 0.0;
    var prevEyeY = p.eye.y;
    for (var i = 0; i < 60; i++) {
      p.step(input, arena, 1 / 120);
      maxStepJump = (p.eye.y - prevEyeY).abs() > maxStepJump
          ? (p.eye.y - prevEyeY).abs()
          : maxStepJump;
      prevEyeY = p.eye.y;
    }
    expect(p.position.y, closeTo(0.2, 1e-4));
    expect(maxStepJump, lessThan(0.05));
  });
}
