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
    );

Map<String, dynamic> _$GameSettingsToJson(_GameSettings instance) =>
    <String, dynamic>{
      'sensitivity': instance.sensitivity,
      'volume': instance.volume,
      'fieldOfView': instance.fieldOfView,
      'invertY': instance.invertY,
    };
