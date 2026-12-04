import 'package:flutter_test/flutter_test.dart';
import 'package:protocol106_client/core/physics/fixed_step_loop.dart';
import 'package:protocol106_client/features/training/game/training_cubit.dart';

void main() {
  const step = 1 / 120;

  test('Simulation takes the same fixed steps at common render rates', () {
    for (final fps in [30, 60, 120]) {
      final loop = FixedStepLoop(fixedDelta: step);
      var simulated = 0.0;
      for (var frame = 0; frame < fps; frame++) {
        loop.advance(1 / fps, (dt) {
          expect(dt, step);
          simulated += dt;
        });
      }
      expect(loop.totalSteps, 120, reason: '$fps FPS');
      expect(simulated, closeTo(1, 1e-10));
      expect(loop.droppedSeconds, 0);
    }
  });

  test('Fractional frames interpolate without advancing early', () {
    final loop = FixedStepLoop(fixedDelta: step);
    expect(loop.advance(step * .5, (_) => fail('Too early')), 0);
    expect(loop.alpha, closeTo(.5, 1e-10));
    expect(loop.advance(step * .75, (_) {}), 1);
    expect(loop.alpha, closeTo(.25, 1e-10));
  });

  test('A long stall is clamped and its dropped time is recorded', () {
    final loop = FixedStepLoop(fixedDelta: step);
    final count = loop.advance(2, (_) {});
    expect(count, lessThanOrEqualTo(12));
    expect(count, greaterThanOrEqualTo(11));
    expect(loop.droppedSeconds, closeTo(1.9, 1e-10));
    expect(count * step + loop.alpha * step, closeTo(.1, 1e-10));
  });

  test(
    'Step budget drops whole backlog steps and retains the fractional pose',
    () {
      final loop = FixedStepLoop(
        fixedDelta: .01,
        maxFrameDelta: 1,
        maxSubSteps: 2,
      );
      expect(loop.advance(.055, (_) {}), 2);
      expect(loop.alpha, closeTo(.5, 1e-10));
      expect(loop.droppedSeconds, closeTo(.03, 1e-10));
      expect(loop.advance(.0051, (_) {}), 1);
      expect(loop.totalSteps, 3);
    },
  );

  test('Invalid frame durations leave the clock usable', () {
    final loop = FixedStepLoop(fixedDelta: step);
    loop.advance(step / 2, (_) {});
    for (final invalid in [0.0, -1.0, double.nan, double.infinity]) {
      expect(loop.advance(invalid, (_) => fail('Invalid step')), 0);
      expect(loop.alpha, closeTo(.5, 1e-10));
      expect(loop.droppedSeconds, 0);
    }
    expect(loop.advance(step, (_) {}), 1);
  });

  test(
    'Resume discards partial time while reset clears session diagnostics',
    () {
      final loop = FixedStepLoop(fixedDelta: step);
      loop.advance(2, (_) {});
      final steps = loop.totalSteps;
      loop.discardRemainder();
      expect(loop.alpha, 0);
      expect(loop.totalSteps, steps);
      expect(loop.droppedSeconds, greaterThan(0));
      loop.reset();
      expect(loop.alpha, 0);
      expect(loop.totalSteps, 0);
      expect(loop.droppedSeconds, 0);
    },
  );

  test('Invalid loop configuration fails before gameplay starts', () {
    for (final invalid in [0.0, -1.0, double.nan, double.infinity]) {
      expect(() => FixedStepLoop(fixedDelta: invalid), throwsArgumentError);
      expect(
        () => FixedStepLoop(fixedDelta: step, maxFrameDelta: invalid),
        throwsArgumentError,
      );
    }
    expect(
      () => FixedStepLoop(fixedDelta: step, maxSubSteps: 0),
      throwsArgumentError,
    );
  });

  test(
    'Training pauses its simulation and resumes without stale partial time',
    () {
      final game = TrainingCubit()..start();
      addTearDown(game.close);
      game.input.forward = 1;
      game.advance(step * 1.5);
      expect(game.simulationLoop.totalSteps, 1);
      final position = game.player.position.clone();
      game.pause();
      game.advance(10);
      expect(game.player.position, position);
      expect(game.simulationLoop.totalSteps, 1);
      game.start();
      expect(game.renderAlpha, 0);
      game.advance(step * .75);
      expect(game.simulationLoop.totalSteps, 1);
      game.advance(step * .5);
      expect(game.simulationLoop.totalSteps, 2);
      game.reset();
      expect(game.simulationLoop.totalSteps, 0);
      expect(game.elapsed, 0);
    },
  );

  test('Training ignores invalid deltas without poisoning movement or HUD', () {
    final game = TrainingCubit()..start();
    addTearDown(game.close);
    for (final invalid in [double.nan, double.infinity, -1.0]) {
      game.advance(invalid);
    }
    game.input.forward = 1;
    game.advance(.1);
    expect(game.player.position.z, greaterThan(-8));
    expect(game.elapsed.isFinite, isTrue);
    expect(game.state.elapsed.isFinite, isTrue);
    expect(game.renderAlpha, inInclusiveRange(0, 1));
  });
}
