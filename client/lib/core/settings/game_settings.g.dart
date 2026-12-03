// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'game_settings.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_GameSettings _$GameSettingsFromJson(Map<String, dynamic> json) =>
    _GameSettings(
      sensitivity: (json['sensitivity'] as num?)?.toDouble() ?? 0.0025,
      volume: (json['volume'] as num?)?.toDouble() ?? 0.45,
      fieldOfView: (json['fieldOfView'] as num?)?.toDouble() ?? 75,
      invertY: json['invertY'] as bool? ?? false,
      smoothLook: json['smoothLook'] as bool? ?? true,
      graphicsPreset:
          $enumDecodeNullable(
            _$GraphicsPresetEnumMap,
            json['graphicsPreset'],
          ) ??
          GraphicsPreset.balanced,
      renderScale: (json['renderScale'] as num?)?.toDouble() ?? 0.9,
      smoothing:
          $enumDecodeNullable(_$EdgeSmoothingEnumMap, json['smoothing']) ??
          EdgeSmoothing.fxaa,
      shadows: json['shadows'] as bool? ?? true,
      ambientOcclusion: json['ambientOcclusion'] as bool? ?? true,
      bloom: json['bloom'] as bool? ?? true,
      adaptiveQuality: json['adaptiveQuality'] as bool? ?? true,
      frameRateLimit: (json['frameRateLimit'] as num?)?.toInt() ?? 60,
      exposure: (json['exposure'] as num?)?.toDouble() ?? 1.0,
      effectsVolume: (json['effectsVolume'] as num?)?.toDouble() ?? 0.7,
      footstepsVolume: (json['footstepsVolume'] as num?)?.toDouble() ?? 0.45,
      weaponSway: (json['weaponSway'] as num?)?.toDouble() ?? 0.65,
      crosshairScale: (json['crosshairScale'] as num?)?.toDouble() ?? 1.0,
      hitMarkers: json['hitMarkers'] as bool? ?? true,
    );

Map<String, dynamic> _$GameSettingsToJson(_GameSettings instance) =>
    <String, dynamic>{
      'sensitivity': instance.sensitivity,
      'volume': instance.volume,
      'fieldOfView': instance.fieldOfView,
      'invertY': instance.invertY,
      'smoothLook': instance.smoothLook,
      'graphicsPreset': _$GraphicsPresetEnumMap[instance.graphicsPreset]!,
      'renderScale': instance.renderScale,
      'smoothing': _$EdgeSmoothingEnumMap[instance.smoothing]!,
      'shadows': instance.shadows,
      'ambientOcclusion': instance.ambientOcclusion,
      'bloom': instance.bloom,
      'adaptiveQuality': instance.adaptiveQuality,
      'frameRateLimit': instance.frameRateLimit,
      'exposure': instance.exposure,
      'effectsVolume': instance.effectsVolume,
      'footstepsVolume': instance.footstepsVolume,
      'weaponSway': instance.weaponSway,
      'crosshairScale': instance.crosshairScale,
      'hitMarkers': instance.hitMarkers,
    };

const _$GraphicsPresetEnumMap = {
  GraphicsPreset.low: 'low',
  GraphicsPreset.balanced: 'balanced',
  GraphicsPreset.high: 'high',
};

const _$EdgeSmoothingEnumMap = {
  EdgeSmoothing.off: 'off',
  EdgeSmoothing.fxaa: 'fxaa',
  EdgeSmoothing.smaa: 'smaa',
  EdgeSmoothing.msaa: 'msaa',
};
