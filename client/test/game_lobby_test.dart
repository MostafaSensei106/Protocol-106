import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:protocol106_client/features/lobby/presentation/game_lobby_page.dart';
import 'package:protocol106_client/game/session/game_launch.dart';

void main() {
  testWidgets(
    'Lobby selects a real map and implemented mode before deployment',
    (tester) async {
      GameLaunch? selected;
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: GameLobbyPage(onDeploy: (launch) => selected = launch),
        ),
      );
      await tester.tap(find.text('PLAY GAME  →'));
      await tester.pumpAndSettle();
      expect(find.text('DEPLOYMENT'), findsOneWidget);
      final trial = find.text('TIME TRIAL');
      await tester.ensureVisible(trial);
      await tester.tap(trial);
      await tester.pump();
      final town = find.text('HILL TOWN');
      await tester.ensureVisible(town);
      await tester.tap(town);
      await tester.pump();
      final deploy = find.text('DEPLOY  →');
      await tester.ensureVisible(deploy);
      await tester.tap(deploy);
      expect(selected?.mode, GameMode.drill);
      expect(selected?.map.id, 'hill_town');
      expect(selected?.map.manifest, 'assets/maps/hill_town/level.json');
      expect(GameMode.defusal.available, isFalse);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Lobby fits phone width and settings remain accessible', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 850);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var opened = false;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: GameLobbyPage(onSettings: () => opened = true),
      ),
    );
    await tester.tap(find.text('SETTINGS'));
    expect(opened, isTrue);
    await tester.tap(find.text('PLAY GAME  →'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
