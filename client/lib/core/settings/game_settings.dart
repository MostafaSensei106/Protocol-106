import 'package:freezed_annotation/freezed_annotation.dart';

part 'game_settings.freezed.dart';
part 'game_settings.g.dart';

@freezed
abstract class GameSettings with _$GameSettings {
  const factory GameSettings({
    @Default(0.0025) double sensitivity,
    @Default(0.45) double volume,
    @Default(75) double fieldOfView,
    @Default(false) bool invertY,
  }) = _GameSettings;
  factory GameSettings.fromJson(Map<String, dynamic> json) =>
      _$GameSettingsFromJson(json);
}
