import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:protocol106_client/core/settings/settings_cubit.dart';
import 'package:protocol106_client/features/training/game/training_state.dart';
import 'package:protocol106_client/features/training/game/training_cubit.dart';
import 'package:protocol106_client/features/training/presentation/buy_menu.dart';
import 'package:protocol106_client/features/training/presentation/touch_controls.dart';
import 'package:protocol106_client/features/training/presentation/training_hud.dart';
import 'package:protocol106_client/features/lobby/presentation/game_lobby_page.dart';

void main() {
  Widget controls({
    ValueChanged<Offset>? onMove,
    ValueChanged<Offset>? onLook,
    ValueChanged<bool>? onFire,
    ValueChanged<bool>? onAim,
  }) => TouchControls(
    onMove: (x, y) => onMove?.call(Offset(x, y)),
    onLook: onLook ?? (_) {},
    onFire: onFire ?? (_) {},
    onAim: onAim ?? (_) {},
    onCrouch: (_) {},
    onSprint: (_) {},
    onJump: () {},
    onReload: () {},
    onPickUp: () {},
    onDrop: () {},
    onSwitchWeapon: () {},
    onSlide: () {},
    onFlash: () {},
    onSmoke: () {},
  );

  Future<void> mount(WidgetTester tester, Widget child, Size size) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: MediaQueryData(size: size),
          child: child,
        ),
      ),
    );
  }

  testWidgets(
    'Moving, aiming and dragging fire work together and release on cancel',
    (tester) async {
      var move = Offset.zero;
      var look = Offset.zero;
      final fire = <bool>[];
      final aim = <bool>[];
      await mount(
        tester,
        controls(
          onMove: (v) => move = v,
          onLook: (v) => look += v,
          onFire: fire.add,
          onAim: aim.add,
        ),
        const Size(740, 360),
      );
      final stick = await tester.startGesture(
        tester.getCenter(find.bySemanticsLabel('Movement joystick')),
        pointer: 1,
      );
      await stick.moveBy(const Offset(0, -100));
      expect(move.dy, 1);
      final aiming = await tester.startGesture(
        tester.getCenter(find.bySemanticsLabel('Aim')),
        pointer: 2,
      );
      final firing = await tester.startGesture(
        tester.getCenter(find.bySemanticsLabel('Fire weapon')),
        pointer: 3,
      );
      await firing.moveBy(const Offset(24, -10));
      expect(fire, [true]);
      expect(aim, [true]);
      expect(look, const Offset(24, -10));
      expect(move.dy, 1);
      await firing.cancel();
      await aiming.up();
      await stick.cancel();
      expect(fire, [true, false]);
      expect(aim, [true, false]);
      expect(move, Offset.zero);
      expect(tester.takeException(), isNull);
    },
  );

  for (final size in [
    const Size(568, 320),
    const Size(844, 390),
    const Size(390, 844),
  ]) {
    testWidgets('HUD and touch targets fit $size without overlapping', (
      tester,
    ) async {
      final settings = SettingsCubit();
      addTearDown(settings.close);
      await mount(
        tester,
        BlocProvider.value(
          value: settings,
          child: Stack(
            children: [
              TrainingHud(
                state: const TrainingState(
                  tactical: true,
                  health: 85,
                  ammo: 20,
                ),
                onPause: () {},
                onBuy: () {},
              ),
              controls(),
            ],
          ),
        ),
        size,
      );
      const labels = [
        'Sprint',
        'Slide',
        'Pick up',
        'Drop',
        'Fire weapon',
        'Aim',
        'Jump',
        'Crouch',
        'Reload',
        'Switch weapon',
        'Flash',
        'Smoke',
        'Movement joystick',
        'Pause training',
      ];
      final bounds = <Rect>[];
      for (final label in labels) {
        final rect = tester.getRect(find.bySemanticsLabel(label));
        expect(rect.left, greaterThanOrEqualTo(0), reason: label);
        expect(rect.top, greaterThanOrEqualTo(0), reason: label);
        expect(rect.right, lessThanOrEqualTo(size.width), reason: label);
        expect(rect.bottom, lessThanOrEqualTo(size.height), reason: label);
        expect(rect.width, greaterThanOrEqualTo(44), reason: label);
        expect(rect.height, greaterThanOrEqualTo(44), reason: label);
        for (var i = 0; i < bounds.length; i++) {
          expect(
            rect.overlaps(bounds[i]),
            isFalse,
            reason: '$label overlaps ${labels[i]}',
          );
        }
        bounds.add(rect);
      }
      expect(find.textContaining('Q  FLASH'), findsNothing);
      expect(find.textContaining('B  EQUIPMENT'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'Phone lobby opens deployment and keeps play and settings reachable',
    (tester) async {
      await mount(tester, const GameLobbyPage(), const Size(740, 360));
      expect(find.text('READY FOR DEPLOYMENT'), findsOneWidget);
      await tester.tap(find.text('PLAY GAME  →'));
      await tester.pumpAndSettle();
      expect(find.text('DEPLOYMENT'), findsOneWidget);
      expect(find.text('SETTINGS'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('Phone equipment purchases use touch labels and close by tap', (
    tester,
  ) async {
    final game = TrainingCubit()
      ..startTacticalRange()
      ..start()
      ..setBuyOpen(true);
    addTearDown(game.close);
    var closed = false;
    await mount(
      tester,
      Stack(
        children: [BuyMenu(game: game, onClose: () => closed = true)],
      ),
      const Size(740, 360),
    );
    final flash = find.text('FLASHBANG  \$200');
    await tester.scrollUntilVisible(
      flash,
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(flash);
    expect(game.session.player.count('flash'), 1);
    await tester.tap(find.text('CLOSE'));
    expect(closed, isTrue);
    expect(tester.takeException(), isNull);
  });
}
