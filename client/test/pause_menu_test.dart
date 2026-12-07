import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:protocol106_client/features/training/game/training_state.dart';
import 'package:protocol106_client/features/training/presentation/training_menu.dart';

void main() {
  testWidgets(
    'Redesigned pause screen shows telemetry, controls and actions without audio sliders',
    (tester) async {
      var resumed = false;
      var restarted = false;
      var openedSettings = false;
      var returned = false;

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(size: Size(1280, 720)),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: TrainingMenu(
              state: const TrainingState(
                phase: GamePhase.paused,
                score: 1250,
                destroyed: 8,
                shots: 20,
                hits: 15,
                elapsed: 75,
              ),
              mapName: 'Parking Deck',
              modeLabel: 'Tactical Range',
              onStart: () => resumed = true,
              onReset: () => restarted = true,
              onSettings: () => openedSettings = true,
              onReturn: () => returned = true,
            ),
          ),
        ),
      );

      expect(find.text('PAUSED'), findsOneWidget);
      expect(find.text('PARKING DECK  //  TACTICAL RANGE'), findsOneWidget);
      expect(find.text('SESSION TELEMETRY'), findsOneWidget);
      expect(find.text('FIELD CONTROLS'), findsOneWidget);
      expect(find.text('1250'), findsOneWidget);
      expect(find.text('75%'), findsOneWidget);
      expect(find.text('01:15'), findsOneWidget);
      expect(find.text('QUICK AUDIO MIX'), findsNothing);
      expect(find.text('MASTER VOLUME'), findsNothing);

      await tester.tap(find.text('RESUME MISSION'));
      await tester.tap(find.text('RESTART'));
      await tester.tap(find.text('SETTINGS'));
      await tester.tap(find.text('RETURN TO LOBBY'));
      expect(resumed, isTrue);
      expect(restarted, isTrue);
      expect(openedSettings, isTrue);
      expect(returned, isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Pause screen fits compact phone viewport without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: Size(390, 844)),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: TrainingMenu(
            state: const TrainingState(
              phase: GamePhase.paused,
              tactical: true,
              health: 84,
              armor: 50,
              money: 1650,
            ),
            onStart: () {},
            onReset: () {},
            onSettings: () {},
          ),
        ),
      ),
    );
    expect(find.text('PAUSED'), findsOneWidget);
    expect(find.text('HP 84  ·  ARMOR 50  ·  \$1650'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
