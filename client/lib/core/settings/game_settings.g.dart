// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'game_settings.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_GameSettings _$GameSettingsFromJson(
  Map<String, dynamic> json,
) => _GameSettings(
  sensitivity: (json['sensitivity'] as num?)?.toDouble() ?? 0.0016,
  volume: (json['volume'] as num?)?.toDouble() ?? 0.45,
  fieldOfView: (json['fieldOfView'] as num?)?.toDouble() ?? 75,
  invertY: json['invertY'] as bool? ?? false,
  smoothLook: json['smoothLook'] as bool? ?? false,
  adsSensitivityScale: (json['adsSensitivityScale'] as num?)?.toDouble() ?? 1.0,
  toggleAim: json['toggleAim'] as bool? ?? false,
  toggleCrouch: json['toggleCrouch'] as bool? ?? false,
  keyBindings:
      (json['keyBindings'] as Map<String, dynamic>?)?.map(
        (k, e) => MapEntry(k, (e as num).toInt()),
      ) ??
      const <String, int>{},
  graphicsPreset:
      $enumDecodeNullable(_$GraphicsPresetEnumMap, json['graphicsPreset']) ??
      GraphicsPreset.balanced,
  renderScale: (json['renderScale'] as num?)?.toDouble() ?? 0.9,
  smoothing:
      $enumDecodeNullable(_$EdgeSmoothingEnumMap, json['smoothing']) ??
      EdgeSmoothing.fxaa,
  shadows: json['shadows'] as bool? ?? true,
  ambientOcclusion: json['ambientOcclusion'] as bool? ?? true,
  aoIntensity: (json['aoIntensity'] as num?)?.toDouble() ?? 0.65,
  aoRadius: (json['aoRadius'] as num?)?.toDouble() ?? 0.33,
  contactShadows: json['contactShadows'] as bool? ?? false,
  screenReflections: json['screenReflections'] as bool? ?? false,
  globalIllumination: json['globalIllumination'] as bool? ?? false,
  reflectionIntensity:
      (json['reflectionIntensity'] as num?)?.toDouble() ?? 0.65,
  bloom: json['bloom'] as bool? ?? true,
  adaptiveQuality: json['adaptiveQuality'] as bool? ?? true,
  frameRateLimit: (json['frameRateLimit'] as num?)?.toInt() ?? 60,
  lightingVersion: (json['lightingVersion'] as num?)?.toInt() ?? 1,
  autoExposure: json['autoExposure'] as bool? ?? true,
  volumetricFog: json['volumetricFog'] as bool? ?? true,
  exposure: (json['exposure'] as num?)?.toDouble() ?? 1.0,
  skyPreset:
      $enumDecodeNullable(_$SkyPresetEnumMap, json['skyPreset']) ??
      SkyPreset.clear,
  timeOfDay: (json['timeOfDay'] as num?)?.toDouble() ?? 12.0,
  dayCycle: json['dayCycle'] as bool? ?? true,
  dayMinutes: (json['dayMinutes'] as num?)?.toDouble() ?? 20.0,
  cloudSpeed: (json['cloudSpeed'] as num?)?.toDouble() ?? 1.0,
  fogEnabled: json['fogEnabled'] as bool? ?? true,
  fogDensity: (json['fogDensity'] as num?)?.toDouble() ?? 0.012,
  fogStart: (json['fogStart'] as num?)?.toDouble() ?? 12.0,
  fogHeightFalloff: (json['fogHeightFalloff'] as num?)?.toDouble() ?? 0.12,
  fogSunScatter: (json['fogSunScatter'] as num?)?.toDouble() ?? 0.3,
  fogTint:
      $enumDecodeNullable(_$FogTintEnumMap, json['fogTint']) ?? FogTint.sky,
  environmentLight: (json['environmentLight'] as num?)?.toDouble() ?? 0.7,
  sunLight: (json['sunLight'] as num?)?.toDouble() ?? 2.0,
  bloomIntensity: (json['bloomIntensity'] as num?)?.toDouble() ?? 0.08,
  contrast: (json['contrast'] as num?)?.toDouble() ?? 1.04,
  saturation: (json['saturation'] as num?)?.toDouble() ?? 0.93,
  temperature: (json['temperature'] as num?)?.toDouble() ?? -0.03,
  effectsVolume: (json['effectsVolume'] as num?)?.toDouble() ?? 0.7,
  footstepsVolume: (json['footstepsVolume'] as num?)?.toDouble() ?? 0.45,
  announcerVolume: (json['announcerVolume'] as num?)?.toDouble() ?? 1.0,
  announcerEnabled: json['announcerEnabled'] as bool? ?? true,
  ambientVolume: (json['ambientVolume'] as num?)?.toDouble() ?? 0.55,
  uiVolume: (json['uiVolume'] as num?)?.toDouble() ?? 0.7,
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
      'adsSensitivityScale': instance.adsSensitivityScale,
      'toggleAim': instance.toggleAim,
      'toggleCrouch': instance.toggleCrouch,
      'keyBindings': instance.keyBindings,
      'graphicsPreset': _$GraphicsPresetEnumMap[instance.graphicsPreset]!,
      'renderScale': instance.renderScale,
      'smoothing': _$EdgeSmoothingEnumMap[instance.smoothing]!,
      'shadows': instance.shadows,
      'ambientOcclusion': instance.ambientOcclusion,
      'aoIntensity': instance.aoIntensity,
      'aoRadius': instance.aoRadius,
      'contactShadows': instance.contactShadows,
      'screenReflections': instance.screenReflections,
      'globalIllumination': instance.globalIllumination,
      'reflectionIntensity': instance.reflectionIntensity,
      'bloom': instance.bloom,
      'adaptiveQuality': instance.adaptiveQuality,
      'frameRateLimit': instance.frameRateLimit,
      'lightingVersion': instance.lightingVersion,
      'autoExposure': instance.autoExposure,
      'volumetricFog': instance.volumetricFog,
      'exposure': instance.exposure,
      'skyPreset': _$SkyPresetEnumMap[instance.skyPreset]!,
      'timeOfDay': instance.timeOfDay,
      'dayCycle': instance.dayCycle,
      'dayMinutes': instance.dayMinutes,
      'cloudSpeed': instance.cloudSpeed,
      'fogEnabled': instance.fogEnabled,
      'fogDensity': instance.fogDensity,
      'fogStart': instance.fogStart,
      'fogHeightFalloff': instance.fogHeightFalloff,
      'fogSunScatter': instance.fogSunScatter,
      'fogTint': _$FogTintEnumMap[instance.fogTint]!,
      'environmentLight': instance.environmentLight,
      'sunLight': instance.sunLight,
      'bloomIntensity': instance.bloomIntensity,
      'contrast': instance.contrast,
      'saturation': instance.saturation,
      'temperature': instance.temperature,
      'effectsVolume': instance.effectsVolume,
      'footstepsVolume': instance.footstepsVolume,
      'announcerVolume': instance.announcerVolume,
      'announcerEnabled': instance.announcerEnabled,
      'ambientVolume': instance.ambientVolume,
      'uiVolume': instance.uiVolume,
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

const _$SkyPresetEnumMap = {
  SkyPreset.clear: 'clear',
  SkyPreset.dawn: 'dawn',
  SkyPreset.sunset: 'sunset',
  SkyPreset.overcast: 'overcast',
  SkyPreset.storm: 'storm',
  SkyPreset.night: 'night',
};

const _$FogTintEnumMap = {
  FogTint.sky: 'sky',
  FogTint.cool: 'cool',
  FogTint.warm: 'warm',
};
