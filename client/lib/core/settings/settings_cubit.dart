import 'dart:convert';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../services/shared_prefs/base_pref_storage_service.dart';
import 'game_settings.dart';

class SettingsCubit extends Cubit<GameSettings> {
  SettingsCubit({this._storage}) : super(const GameSettings());
  final BasePrefStorageService? _storage;
  Future<void> load() async {
    final value = await _storage?.getData<String>(key: 'game_settings');
    if (value == null || isClosed) return;
    try {
      final decoded = GameSettings.fromJson(
        jsonDecode(value) as Map<String, dynamic>,
      );
      emit(
        decoded.copyWith(
          sensitivity: decoded.sensitivity.clamp(0.0005, 0.006),
          volume: decoded.volume.clamp(0, 1),
          fieldOfView: decoded.fieldOfView.clamp(60, 100),
          renderScale: decoded.renderScale.clamp(0.6, 1),
          exposure: decoded.exposure.clamp(0.4, 2.5),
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
          weaponSway: decoded.weaponSway.clamp(0, 1),
          crosshairScale: decoded.crosshairScale.clamp(0.6, 1.5),
          frameRateLimit: [30, 60, 120].contains(decoded.frameRateLimit)
              ? decoded.frameRateLimit
              : 60,
        ),
      );
    } on FormatException {
      return;
    } on TypeError {
      return;
    } on ArgumentError {
      return;
    }
  }

  Future<void> reset() => update(const GameSettings());

  Future<void> applyPreset(GraphicsPreset preset) => update(switch (preset) {
    GraphicsPreset.low => state.copyWith(
      graphicsPreset: preset,
      renderScale: 0.75,
      smoothing: EdgeSmoothing.fxaa,
      shadows: false,
      ambientOcclusion: false,
      bloom: false,
      adaptiveQuality: true,
    ),
    GraphicsPreset.balanced => state.copyWith(
      graphicsPreset: preset,
      renderScale: 0.9,
      smoothing: EdgeSmoothing.fxaa,
      shadows: true,
      ambientOcclusion: true,
      bloom: true,
      adaptiveQuality: true,
    ),
    GraphicsPreset.high => state.copyWith(
      graphicsPreset: preset,
      renderScale: 1,
      smoothing: EdgeSmoothing.smaa,
      shadows: true,
      ambientOcclusion: true,
      bloom: true,
      adaptiveQuality: false,
    ),
  });

  Future<void> update(GameSettings settings) async {
    emit(settings);
    await _storage?.setData(
      key: 'game_settings',
      value: jsonEncode(settings.toJson()),
    );
  }
}
