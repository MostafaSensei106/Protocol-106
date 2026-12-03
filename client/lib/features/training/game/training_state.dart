import 'package:freezed_annotation/freezed_annotation.dart';

import 'weapon_state.dart';

part 'training_state.freezed.dart';

enum GamePhase { ready, loading, playing, paused, failed }

@freezed
abstract class TrainingState with _$TrainingState {
  const factory TrainingState({
    @Default(GamePhase.ready) GamePhase phase,
    @Default(0) int score,
    @Default(0) int lastDamage,
    @Default(0) int scoreAward,
    @Default(false) bool headshot,
    @Default(0) double combatTextTime,
    @Default(0) double flashOpacity,
    @Default(0) double smokeOpacity,
    @Default(2) int flashCount,
    @Default(2) int smokeCount,
    @Default(0) int hits,
    @Default(0) int shots,
    @Default(0) int destroyed,
    @Default(30) int ammo,
    @Default(WeaponType.rifle) WeaponType weapon,
    @Default(false) bool reloading,
    @Default(false) bool aiming,
    @Default(false) bool sliding,
    @Default(0) double reloadProgress,
    @Default(0) double hitMarker,
    @Default(0) double crosshairSpread,
    @Default(0) double elapsed,
    @Default('') String notice,
    @Default('') String pickupPrompt,
    @Default(['M4A1', 'M1911']) List<String> slots,
    String? error,
  }) = _TrainingState;
}
