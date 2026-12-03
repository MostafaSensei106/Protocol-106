import 'package:freezed_annotation/freezed_annotation.dart';
part 'game_settings.freezed.dart';
part 'game_settings.g.dart';

enum GraphicsPreset { low, balanced, high }

enum EdgeSmoothing { off, fxaa, smaa, msaa }

@freezed
abstract class GameSettings with _$GameSettings {
  const factory GameSettings({
    @Default(0.0025) double sensitivity,
    @Default(0.45) double volume,
    @Default(75) double fieldOfView,
    @Default(false) bool invertY,
    @Default(true) bool smoothLook,
    @Default(GraphicsPreset.balanced) GraphicsPreset graphicsPreset,
    @Default(0.9) double renderScale,
    @Default(EdgeSmoothing.fxaa) EdgeSmoothing smoothing,
    @Default(true) bool shadows,
    @Default(true) bool ambientOcclusion,
    @Default(true) bool bloom,
    @Default(true) bool adaptiveQuality,
    @Default(60) int frameRateLimit,
    @Default(1.0) double exposure,
    @Default(0.7) double effectsVolume,
    @Default(0.45) double footstepsVolume,
    @Default(0.65) double weaponSway,
    @Default(1.0) double crosshairScale,
    @Default(true) bool hitMarkers,
  }) = _GameSettings;
  factory GameSettings.fromJson(Map<String, dynamic> json) =>
      _$GameSettingsFromJson(json);
}
