import 'dart:convert';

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
          announcerVolume: 0.85,
          announcerEnabled: false,
          ambientVolume: 0.35,
          uiVolume: 0.5,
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
  test(
    'Lighting migration persists once and respects later opt-outs',
    () async {
      SharedPreferences.setMockInitialValues({
        'game_settings': jsonEncode({
          'dayCycle': false,
          'exposure': .8,
          'sunLight': 1.4,
          'environmentLight': .9,
          'fogDensity': .025,
        }),
      });
      final prefs = await SharedPreferences.getInstance();
      final storage = SharedPrefsService(prefs);
      final cubit = SettingsCubit(storage: storage);
      addTearDown(cubit.close);
      await cubit.load();
      expect(cubit.state.dayCycle, isTrue);
      expect(cubit.state.autoExposure, isTrue);
      expect(cubit.state.volumetricFog, isTrue);
      expect(cubit.state.exposure, .8);
      expect(cubit.state.sunLight, 1.4);
      expect(cubit.state.environmentLight, .9);
      expect(cubit.state.fogDensity, .025);
      final saved = jsonDecode(prefs.getString('game_settings')!) as Map;
      expect(saved['lightingVersion'], 2);
      await cubit.update(
        cubit.state.copyWith(
          dayCycle: false,
          autoExposure: false,
          volumetricFog: false,
        ),
      );
      final reopened = SettingsCubit(storage: storage);
      addTearDown(reopened.close);
      await reopened.load();
      expect(reopened.state.dayCycle, isFalse);
      expect(reopened.state.autoExposure, isFalse);
      expect(reopened.state.volumetricFog, isFalse);
      expect(reopened.state.exposure, .8);
    },
  );
  test(
    'Balanced restores the rendering look without resetting audio or input',
    () async {
      final cubit = SettingsCubit();
      addTearDown(cubit.close);
      await cubit.update(
        cubit.state.copyWith(
          exposure: 2.5,
          bloomIntensity: .5,
          environmentLight: 2,
          reflectionIntensity: 1,
          aoIntensity: 1.5,
          screenReflections: true,
          globalIllumination: true,
          volume: .2,
          sensitivity: .003,
        ),
      );
      await cubit.applyPreset(GraphicsPreset.balanced);
      const defaults = GameSettings();
      expect(cubit.state.exposure, defaults.exposure);
      expect(cubit.state.bloomIntensity, defaults.bloomIntensity);
      expect(cubit.state.reflectionIntensity, defaults.reflectionIntensity);
      expect(cubit.state.environmentLight, defaults.environmentLight);
      expect(cubit.state.screenReflections, isFalse);
      expect(cubit.state.globalIllumination, isFalse);
      expect(cubit.state.renderScale, 1);
      expect(cubit.state.adaptiveQuality, isFalse);
      expect(cubit.state.volume, .2);
      expect(cubit.state.sensitivity, .003);
    },
  );
  test('Look v2 updates old defaults while retaining authored overrides and opt-outs', () async {
    SharedPreferences.setMockInitialValues({
      'game_settings': jsonEncode({
        'lightingVersion': 1,
        'reflectionIntensity': .65,
        'bloomIntensity': .08,
        'environmentLight': .9,
        'exposure': 1.3,
        'dayCycle': false,
        'autoExposure': false,
        'volumetricFog': false,
      }),
    });
    final storage = SharedPrefsService(await SharedPreferences.getInstance());
    final cubit = SettingsCubit(storage: storage);
    addTearDown(cubit.close);
    await cubit.load();
    expect(cubit.state.lightingVersion, 2);
    expect(cubit.state.reflectionIntensity, .3);
    expect(cubit.state.bloomIntensity, .035);
    expect(cubit.state.environmentLight, .9);
    expect(cubit.state.exposure, 1.3);
    expect(cubit.state.dayCycle, isFalse);
    expect(cubit.state.autoExposure, isFalse);
    expect(cubit.state.volumetricFog, isFalse);
  });
  test('Older saved preferences get safe graphics and audio defaults', () {
    final settings = GameSettings.fromJson({'volume': 0.6, 'fieldOfView': 80});
    expect(settings.smoothing, EdgeSmoothing.smaa);
    expect(settings.shadows, isTrue);
    expect(settings.volume, 0.6);
    expect(settings.announcerEnabled, isTrue);
    expect(settings.announcerVolume, 1.0);
    expect(settings.ambientVolume, 0.55);
    expect(settings.uiVolume, 0.7);
  });
  testWidgets('Audio settings separate announcer, combat, ambient and UI mix', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const Protocol106App());
    tester.state<NavigatorState>(find.byType(Navigator)).pushNamed('/settings');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('AUDIO'));
    await tester.tap(find.text('AUDIO'));
    await tester.pumpAndSettle();
    expect(find.text('KILLSTREAK & ANNOUNCER'), findsOneWidget);
    expect(find.text('ANNOUNCER CALLOUTS'), findsOneWidget);
    expect(find.text('ANNOUNCER VOICE VOLUME'), findsOneWidget);
    expect(find.text('AMBIENT & ENVIRONMENT'), findsOneWidget);
    expect(find.text('UI & MENU SOUNDS'), findsOneWidget);
    expect(find.text('FIRST BLOOD'), findsOneWidget);
    expect(find.text('DOUBLE KILL'), findsOneWidget);
    expect(find.text('TRIPLE KILL'), findsOneWidget);
    expect(find.text('RAMPAGE'), findsOneWidget);
    expect(find.text('DOMINATING'), findsOneWidget);
    expect(find.text('UNSTOPPABLE'), findsOneWidget);
    expect(find.text('ANNIHILATION'), findsOneWidget);
    expect(find.text('ERADICATION'), findsOneWidget);
    expect(find.text('HEADSHOT'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Dedicated settings page opens and returns to the range', (
    tester,
  ) async {
    await tester.pumpWidget(const Protocol106App());
    tester.state<NavigatorState>(find.byType(Navigator)).pushNamed('/settings');
    await tester.pumpAndSettle();
    expect(find.text('SETTINGS'), findsOneWidget);
    expect(find.text('EDGE SMOOTHING'), findsOneWidget);
    await tester.ensureVisible(find.text('AUDIO'));
    await tester.tap(find.text('AUDIO'));
    await tester.pumpAndSettle();
    expect(find.text('MASTER VOLUME'), findsOneWidget);
    await tester.tap(find.text('← BACK'));
    await tester.pumpAndSettle();
    expect(find.text('PROTOCOL'), findsOneWidget);
    expect(find.text('106'), findsOneWidget);
  });
  testWidgets('Launcher and settings fit a phone width', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const Protocol106App());
    expect(tester.takeException(), isNull);
    tester.state<NavigatorState>(find.byType(Navigator)).pushNamed('/settings');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'Settings separate environment from graphics and collapse advanced controls',
    (tester) async {
      await tester.pumpWidget(const Protocol106App());
      tester
          .state<NavigatorState>(find.byType(Navigator))
          .pushNamed('/settings');
      await tester.pumpAndSettle();
      expect(find.text('GRAPHICS ADAPTER'), findsOneWidget);
      expect(find.text('GLOBAL ILLUMINATION'), findsNothing);
      await tester.ensureVisible(find.text('+ LIGHTING & EFFECTS'));
      await tester.tap(find.text('+ LIGHTING & EFFECTS'));
      await tester.pumpAndSettle();
      expect(find.text('GLOBAL ILLUMINATION'), findsOneWidget);
      await tester.ensureVisible(find.text('ENVIRONMENT'));
      await tester.tap(find.text('ENVIRONMENT'));
      await tester.pumpAndSettle();
      expect(find.text('SKY / WEATHER'), findsOneWidget);
      expect(find.text('GLOBAL ILLUMINATION'), findsNothing);
      expect(find.text('FOG DENSITY'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
