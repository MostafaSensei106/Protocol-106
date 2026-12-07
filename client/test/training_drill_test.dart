import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:protocol106_client/core/settings/settings_cubit.dart';
import 'package:protocol106_client/features/training/game/training_cubit.dart';
import 'package:protocol106_client/features/training/game/training_drill.dart';
import 'package:protocol106_client/features/training/game/training_state.dart';
import 'package:protocol106_client/features/training/presentation/training_hud.dart';
import 'package:protocol106_client/features/training/presentation/training_menu.dart';

void main() {
  test(
    'Drill seals one result at the same simulation deadline at 30/60/120 Hz',
    () {
      for (final hz in [30, 60, 120]) {
        final drill = TrainingDrill(duration: 1)..start();
        var snapshots = 0;
        for (var i = 0; i < hz * 2; i++) {
          drill.step(1 / hz, () {
            snapshots++;
            return (score: 150, shots: 4, hits: 3, targets: 1);
          });
        }
        expect(drill.phase, DrillPhase.complete);
        expect(drill.remaining, 0);
        expect(drill.accuracy, .75);
        expect(snapshots, 1);
        drill.start();
        expect(drill.result, isNull);
        expect(drill.remaining, 1);
        drill.step(double.nan, () => throw StateError('Invalid time'));
        expect(drill.remaining, 1);
      }
      expect(() => TrainingDrill(duration: 0), throwsArgumentError);
    },
  );

  test('Real gameplay scoring, pause, completion, held fire and retry', () {
    final game = TrainingCubit();
    addTearDown(game.close);
    game.startDrill();
    game.start();
    game.player.pitch = math.atan2(
      game.targets.first.position.y - game.player.eye.y,
      game.targets.first.position.z - game.player.eye.z,
    );
    game.input.firing = true;
    for (var i = 0; i < 5; i++) {
      game.advance(.1);
    }
    expect(game.score, greaterThan(0));
    game.pause();
    final remaining = game.drill.remaining;
    game.advance(10);
    expect(game.drill.remaining, remaining);
    game.start();
    game.input.clear();
    while (game.drill.phase == DrillPhase.running) {
      game.advance(.1);
    }
    final result = game.drill.result!;
    expect(result.score, game.score);
    expect(result.hits, game.hits);
    final rounds = game.weapon.ammo;
    game.input.firing = true;
    for (var i = 0; i < 10; i++) {
      game.advance(.1);
    }
    expect(game.shots, result.shots);
    expect(game.weapon.ammo, rounds);
    expect(game.drill.result, result);
    game.startDrill();
    expect(game.score, 0);
    expect(game.shots, 0);
    expect(game.drill.remaining, 60);
    expect(game.drill.result, isNull);
    game.reset();
    expect(game.drill.phase, DrillPhase.idle);
  });

  testWidgets('Menu exposes drill and HUD presents sealed results', (
    tester,
  ) async {
    var started = false;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: TrainingMenu(
          state: const TrainingState(),
          onStart: () {},
          onReset: () {},
          onSettings: () {},
          onDrill: () => started = true,
        ),
      ),
    );
    await tester.tap(find.text('60 SECOND DRILL'));
    expect(started, isTrue);
    final drill = TrainingDrill(duration: 1)..start();
    drill.step(1, () => (score: 150, shots: 4, hits: 3, targets: 1));
    final settings = SettingsCubit();
    addTearDown(settings.close);
    await tester.pumpWidget(
      BlocProvider.value(
        value: settings,
        child: MediaQuery(
          data: const MediaQueryData(size: Size(800, 600)),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: TrainingHud(
              state: const TrainingState(),
              onPause: () {},
              drill: drill,
            ),
          ),
        ),
      ),
    );
    expect(find.textContaining('DRILL COMPLETE  150 PTS  75%'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
