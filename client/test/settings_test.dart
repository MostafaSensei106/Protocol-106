import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:protocol106_client/core/settings/game_settings.dart';
import 'package:protocol106_client/core/settings/settings_cubit.dart';
import 'package:protocol106_client/core/services/shared_prefs/shared_prefs_service.dart';
import 'package:protocol106_client/main.dart';
import 'package:flutter/widgets.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'Graphics presets apply actual budgets and survive local persistence',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = SharedPrefsService(await SharedPreferences.getInstance());
      final cubit = SettingsCubit(storage: prefs);
      addTearDown(cubit.close);
      await cubit.applyPreset(GraphicsPreset.low);
      expect(cubit.state.shadows, isFalse);
      expect(cubit.state.renderScale, 0.75);
      await cubit.update(
        cubit.state.copyWith(
          sensitivity: 0.003,
          footstepsVolume: 0.2,
          fogDensity: .025,
          fogTint: FogTint.cool,
          sunLight: 1.4,
          environmentLight: .9,
        ),
      );
      final restored = SettingsCubit(storage: prefs);
      addTearDown(restored.close);
      await restored.load();
      expect(restored.state, cubit.state);
      await restored.reset();
      expect(restored.state, const GameSettings());
    },
  );
  test('Older saved preferences get safe graphics defaults', () {
    final settings = GameSettings.fromJson({'volume': 0.6, 'fieldOfView': 80});
    expect(settings.smoothing, EdgeSmoothing.fxaa);
    expect(settings.shadows, isTrue);
    expect(settings.volume, 0.6);
  });
  testWidgets('Dedicated settings page opens and returns to the range', (
    tester,
  ) async {
    await tester.pumpWidget(const Protocol106App());
    await tester.scrollUntilVisible(find.text('ALL SETTINGS  →'), 150);
    await tester.tap(find.text('ALL SETTINGS  →'));
    await tester.pumpAndSettle();
    expect(find.text('SETTINGS'), findsOneWidget);
    expect(find.text('EDGE SMOOTHING'), findsOneWidget);
    await tester.tap(find.text('AUDIO'));
    await tester.pumpAndSettle();
    expect(find.text('MASTER VOLUME'), findsOneWidget);
    await tester.tap(find.text('← BACK'));
    await tester.pumpAndSettle();
    expect(find.text('FIELD\nOPS.'), findsOneWidget);
  });
  testWidgets('Launcher and settings fit a phone width', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const Protocol106App());
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(find.text('ALL SETTINGS  →'), 200);
    await tester.tap(find.text('ALL SETTINGS  →'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
