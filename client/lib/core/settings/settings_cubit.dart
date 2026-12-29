import 'dart:convert';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../services/shared_prefs/base_pref_storage_service.dart';
import 'game_settings.dart';
import '../input/game_actions.dart';

class SettingsCubit extends Cubit<GameSettings> {
  SettingsCubit({this._storage}) : super(const GameSettings());
  final BasePrefStorageService? _storage;
  Future<void> load() async {
    final value = await _storage?.getData<String>(key: 'game_settings');
    if (value == null || isClosed) return;
    try {
      final json = jsonDecode(value) as Map<String, dynamic>;
      final version = (json['lightingVersion'] as num? ?? 0).toInt();
      final migrateLighting = version < 2;
      if (version < 1) {
        json['dayCycle'] = true;
        json['autoExposure'] = true;
        json['volumetricFog'] = true;
      }
      if (migrateLighting) {
        const defaults = GameSettings();
        final adjustments = <String, (double, double)>{
          'reflectionIntensity': (.65, defaults.reflectionIntensity),
          'aoIntensity': (.65, defaults.aoIntensity),
          'aoRadius': (.33, defaults.aoRadius),
          'environmentLight': (.7, defaults.environmentLight),
          'sunLight': (2, defaults.sunLight),
          'bloomIntensity': (.08, defaults.bloomIntensity),
          'contrast': (1.04, defaults.contrast),
          'saturation': (.93, defaults.saturation),
          'temperature': (-.03, defaults.temperature),
        };
        for (final entry in adjustments.entries) {
          final value = json[entry.key];
          if (value is num && (value - entry.value.$1).abs() < .000001) {
            json[entry.key] = entry.value.$2;
          }
        }
        if (json['graphicsPreset'] == 'balanced' &&
            json['renderScale'] == .9 &&
            json['smoothing'] == 'fxaa') {
          json['renderScale'] = 1.0;
          json['smoothing'] = 'smaa';
          json['adaptiveQuality'] = false;
        }
        json['lightingVersion'] = 2;
      }
      final decoded = GameSettings.fromJson(json);
      emit(
        decoded.copyWith(
          sensitivity: decoded.sensitivity.clamp(0.0003, 0.005),
          adsSensitivityScale: decoded.adsSensitivityScale.clamp(.25, 1.5),
          keyBindings: GameBindings.sanitize(decoded.keyBindings),
          volume: decoded.volume.clamp(0, 1),
          fieldOfView: decoded.fieldOfView.clamp(60, 100),
          renderScale: decoded.renderScale.clamp(0.6, 1),
          aoIntensity: decoded.aoIntensity.clamp(0, 1.5),
          aoRadius: decoded.aoRadius.clamp(.05, 1),
          reflectionIntensity: decoded.reflectionIntensity.clamp(0, 1),
          contactShadows: json.containsKey('contactShadows')
              ? decoded.contactShadows
              : decoded.graphicsPreset == GraphicsPreset.high,
          exposure: decoded.exposure.clamp(0.4, 2.5),
          timeOfDay: decoded.timeOfDay.clamp(0, 24),
          dayMinutes: decoded.dayMinutes.clamp(1, 120),
          cloudSpeed: decoded.cloudSpeed.clamp(0, 5),
          fogDensity: decoded.fogDensity.clamp(0, .08),
          fogStart: decoded.fogStart.clamp(0, 50),
          fogHeightFalloff: decoded.fogHeightFalloff.clamp(0, 1),
          fogSunScatter: decoded.fogSunScatter.clamp(0, 1),
          environmentLight: decoded.environmentLight.clamp(.1, 2),
          sunLight: decoded.sunLight.clamp(0, 5),
          bloomIntensity: decoded.bloomIntensity.clamp(0, .5),
          contrast: decoded.contrast.clamp(.7, 1.4),
          saturation: decoded.saturation.clamp(0, 1.5),
          temperature: decoded.temperature.clamp(-1, 1),
          effectsVolume: decoded.effectsVolume.clamp(0, 1),
          footstepsVolume: decoded.footstepsVolume.clamp(0, 1),
          announcerVolume: decoded.announcerVolume.clamp(0, 1),
          ambientVolume: decoded.ambientVolume.clamp(0, 1),
          uiVolume: decoded.uiVolume.clamp(0, 1),
          weaponSway: decoded.weaponSway.clamp(0, 1),
          crosshairScale: decoded.crosshairScale.clamp(0.6, 1.5),
          frameRateLimit: [30, 60, 120].contains(decoded.frameRateLimit)
              ? decoded.frameRateLimit
              : 60,
        ),
      );
      if (migrateLighting) {
        await _storage?.setData(
          key: 'game_settings',
          value: jsonEncode(state.toJson()),
        );
      }
    } on FormatException {
      return;
    } on TypeError {
      return;
    } on ArgumentError {
      return;
    }
  }

  Future<void> reset() => update(const GameSettings());

  Future<void> applyPreset(GraphicsPreset preset) {
    const defaults = GameSettings();
    final look = state.copyWith(
      lightingVersion: defaults.lightingVersion,
      exposure: defaults.exposure,
      environmentLight: defaults.environmentLight,
      sunLight: defaults.sunLight,
      bloomIntensity: defaults.bloomIntensity,
      contrast: defaults.contrast,
      saturation: defaults.saturation,
      temperature: defaults.temperature,
      aoIntensity: defaults.aoIntensity,
      aoRadius: defaults.aoRadius,
      reflectionIntensity: defaults.reflectionIntensity,
      fogDensity: defaults.fogDensity,
      fogStart: defaults.fogStart,
      fogHeightFalloff: defaults.fogHeightFalloff,
      fogSunScatter: defaults.fogSunScatter,
      autoExposure: true,
      fogEnabled: true,
      volumetricFog: true,
    );
    return update(switch (preset) {
      GraphicsPreset.low => look.copyWith(
        graphicsPreset: preset,
        renderScale: 0.75,
        smoothing: EdgeSmoothing.fxaa,
        shadows: false,
        ambientOcclusion: false,
        contactShadows: false,
        screenReflections: false,
        globalIllumination: false,
        bloom: false,
        adaptiveQuality: true,
      ),
      GraphicsPreset.balanced => look.copyWith(
        graphicsPreset: preset,
        renderScale: 1,
        smoothing: EdgeSmoothing.smaa,
        shadows: true,
        ambientOcclusion: true,
        contactShadows: false,
        screenReflections: false,
        globalIllumination: false,
        bloom: true,
        adaptiveQuality: false,
      ),
      GraphicsPreset.high => look.copyWith(
        graphicsPreset: preset,
        renderScale: 1,
        smoothing: EdgeSmoothing.smaa,
        shadows: true,
        ambientOcclusion: true,
        contactShadows: true,
        screenReflections: false,
        globalIllumination: false,
        bloom: true,
        adaptiveQuality: false,
      ),
    });
  }

  Future<void> update(GameSettings settings) async {
    emit(settings);
    await _storage?.setData(
      key: 'game_settings',
      value: jsonEncode(settings.toJson()),
    );
  }
}
