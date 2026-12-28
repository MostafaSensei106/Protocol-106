import 'package:freezed_annotation/freezed_annotation.dart';

import '../rendering/sky_clock.dart';

part 'game_settings.freezed.dart';
part 'game_settings.g.dart';

enum GraphicsPreset { low, balanced, high }

enum FogTint { sky, cool, warm }

enum EdgeSmoothing { off, fxaa, smaa, msaa }

@freezed
abstract class GameSettings with _$GameSettings {
  const factory GameSettings({
    @Default(0.0016) double sensitivity,
    @Default(0.45) double volume,
    @Default(75) double fieldOfView,
    @Default(false) bool invertY,
    @Default(false) bool smoothLook,
    @Default(1.0) double adsSensitivityScale,
    @Default(false) bool toggleAim,
    @Default(false) bool toggleCrouch,
    @Default(<String, int>{}) Map<String, int> keyBindings,
    @Default(GraphicsPreset.balanced) GraphicsPreset graphicsPreset,
    @Default(0.9) double renderScale,
    @Default(EdgeSmoothing.fxaa) EdgeSmoothing smoothing,
    @Default(true) bool shadows,
    @Default(true) bool ambientOcclusion,
    @Default(0.65) double aoIntensity,
    @Default(0.33) double aoRadius,
    @Default(false) bool contactShadows,
    @Default(false) bool screenReflections,
    @Default(false) bool globalIllumination,
    @Default(0.65) double reflectionIntensity,
    @Default(true) bool bloom,
    @Default(true) bool adaptiveQuality,
    @Default(60) int frameRateLimit,
    @Default(1) int lightingVersion,
    @Default(true) bool autoExposure,
    @Default(true) bool volumetricFog,
    @Default(1.0) double exposure,
    @Default(SkyPreset.clear) SkyPreset skyPreset,
    @Default(12.0) double timeOfDay,
    @Default(true) bool dayCycle,
    @Default(20.0) double dayMinutes,
    @Default(1.0) double cloudSpeed,
    @Default(true) bool fogEnabled,
    @Default(0.012) double fogDensity,
    @Default(12.0) double fogStart,
    @Default(0.12) double fogHeightFalloff,
    @Default(0.3) double fogSunScatter,
    @Default(FogTint.sky) FogTint fogTint,
    @Default(0.7) double environmentLight,
    @Default(2.0) double sunLight,
    @Default(0.08) double bloomIntensity,
    @Default(1.04) double contrast,
    @Default(0.93) double saturation,
    @Default(-0.03) double temperature,
    @Default(0.7) double effectsVolume,
    @Default(0.45) double footstepsVolume,
    @Default(1.0) double announcerVolume,
    @Default(true) bool announcerEnabled,
    @Default(0.55) double ambientVolume,
    @Default(0.7) double uiVolume,
    @Default(0.65) double weaponSway,
    @Default(1.0) double crosshairScale,
    @Default(true) bool hitMarkers,
  }) = _GameSettings;
  factory GameSettings.fromJson(Map<String, dynamic> json) =>
      _$GameSettingsFromJson(json);
}
