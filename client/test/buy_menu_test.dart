import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:protocol106_client/core/settings/settings_cubit.dart';
import 'package:protocol106_client/features/training/game/training_cubit.dart';
import 'package:protocol106_client/features/training/game/training_state.dart';
import 'package:protocol106_client/features/training/presentation/buy_menu.dart';
import 'package:protocol106_client/features/training/presentation/training_hud.dart';

void main() {
  testWidgets(
    'Shop buys and refunds actual equipment without pausing the session',
    (tester) async {
      final game = TrainingCubit()
        ..startTacticalRange()
        ..start()
        ..setBuyOpen(true);
      addTearDown(game.close);
      var closed = false;
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: BlocBuilder<TrainingCubit, TrainingState>(
            bloc: game,
            builder: (_, state) => Stack(
              children: [BuyMenu(game: game, onClose: () => closed = true)],
            ),
          ),
        ),
      );
      expect(find.text('EQUIPMENT  /  \$800'), findsOneWidget);
      final flash = find.text('[7] FLASHBANG  \$200');
      await tester.ensureVisible(flash);
      await tester.tap(flash);
      await tester.pump();
      expect(game.session.player.count('flash'), 1);
      expect(game.session.player.wallet.balance, 600);
      final refund = find.text('FLASHBANG  +\$200');
      await tester.ensureVisible(refund);
      await tester.tap(refund);
      await tester.pump();
      expect(game.session.player.count('flash'), 0);
      expect(game.session.player.wallet.balance, 800);
      await tester.sendKeyEvent(LogicalKeyboardKey.digit8);
      await tester.pump();
      expect(game.session.player.count('smoke'), 1);
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pump();
      expect(game.session.player.count('smoke'), 0);
      expect(game.state.phase, GamePhase.playing);
      expect(find.text('EQUIPMENT  /  \$800'), findsOneWidget);
      await tester.tap(find.text('CLOSE  [B / ESC]'));
      expect(closed, isTrue);
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant({TargetPlatform.linux}),
  );

  testWidgets(
    'Shop fits a small viewport and HUD reads actual account values',
    (tester) async {
      tester.view.physicalSize = const Size(480, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final game = TrainingCubit()
        ..startTacticalRange()
        ..start()
        ..setBuyOpen(true);
      final settings = SettingsCubit();
      addTearDown(game.close);
      addTearDown(settings.close);
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Stack(
            children: [BuyMenu(game: game, onClose: () {})],
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      game.setBuyOpen(false);
      game.buy('armor', 'armor');
      await tester.pumpWidget(
        BlocProvider.value(
          value: settings,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: TrainingHud(state: game.state, onPause: () {}),
          ),
        ),
      );
      expect(find.textContaining('ARMOR 100'), findsOneWidget);
      expect(find.textContaining('\$150'), findsOneWidget);
      expect(find.textContaining('MAGS'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant({TargetPlatform.linux}),
  );
}
