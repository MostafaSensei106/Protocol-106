// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'training_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$TrainingState {

 GamePhase get phase; int get score; int get lastDamage; int get scoreAward; bool get headshot; double get combatTextTime; double get flashOpacity; double get smokeOpacity; int get flashCount; int get smokeCount; int get hits; int get shots; int get destroyed; int get ammo; WeaponType get weapon; bool get reloading; bool get aiming; bool get sliding; double get reloadProgress; double get hitMarker; double get crosshairSpread; double get elapsed; String get notice; String get pickupPrompt; List<String> get slots; String? get error;
/// Create a copy of TrainingState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TrainingStateCopyWith<TrainingState> get copyWith => _$TrainingStateCopyWithImpl<TrainingState>(this as TrainingState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as TrainingState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TrainingState&&(identical(other.phase, _this.phase) || other.phase == _this.phase)&&(identical(other.score, _this.score) || other.score == _this.score)&&(identical(other.lastDamage, _this.lastDamage) || other.lastDamage == _this.lastDamage)&&(identical(other.scoreAward, _this.scoreAward) || other.scoreAward == _this.scoreAward)&&(identical(other.headshot, _this.headshot) || other.headshot == _this.headshot)&&(identical(other.combatTextTime, _this.combatTextTime) || other.combatTextTime == _this.combatTextTime)&&(identical(other.flashOpacity, _this.flashOpacity) || other.flashOpacity == _this.flashOpacity)&&(identical(other.smokeOpacity, _this.smokeOpacity) || other.smokeOpacity == _this.smokeOpacity)&&(identical(other.flashCount, _this.flashCount) || other.flashCount == _this.flashCount)&&(identical(other.smokeCount, _this.smokeCount) || other.smokeCount == _this.smokeCount)&&(identical(other.hits, _this.hits) || other.hits == _this.hits)&&(identical(other.shots, _this.shots) || other.shots == _this.shots)&&(identical(other.destroyed, _this.destroyed) || other.destroyed == _this.destroyed)&&(identical(other.ammo, _this.ammo) || other.ammo == _this.ammo)&&(identical(other.weapon, _this.weapon) || other.weapon == _this.weapon)&&(identical(other.reloading, _this.reloading) || other.reloading == _this.reloading)&&(identical(other.aiming, _this.aiming) || other.aiming == _this.aiming)&&(identical(other.sliding, _this.sliding) || other.sliding == _this.sliding)&&(identical(other.reloadProgress, _this.reloadProgress) || other.reloadProgress == _this.reloadProgress)&&(identical(other.hitMarker, _this.hitMarker) || other.hitMarker == _this.hitMarker)&&(identical(other.crosshairSpread, _this.crosshairSpread) || other.crosshairSpread == _this.crosshairSpread)&&(identical(other.elapsed, _this.elapsed) || other.elapsed == _this.elapsed)&&(identical(other.notice, _this.notice) || other.notice == _this.notice)&&(identical(other.pickupPrompt, _this.pickupPrompt) || other.pickupPrompt == _this.pickupPrompt)&&const DeepCollectionEquality().equals(other.slots, _this.slots)&&(identical(other.error, _this.error) || other.error == _this.error));
}


@override
int get hashCode {
  final _this = this as TrainingState;
  return Object.hashAll([runtimeType,_this.phase,_this.score,_this.lastDamage,_this.scoreAward,_this.headshot,_this.combatTextTime,_this.flashOpacity,_this.smokeOpacity,_this.flashCount,_this.smokeCount,_this.hits,_this.shots,_this.destroyed,_this.ammo,_this.weapon,_this.reloading,_this.aiming,_this.sliding,_this.reloadProgress,_this.hitMarker,_this.crosshairSpread,_this.elapsed,_this.notice,_this.pickupPrompt,const DeepCollectionEquality().hash(_this.slots),_this.error]);
}

@override
String toString() {
  final _this = this as TrainingState;
  return 'TrainingState(phase: ${_this.phase}, score: ${_this.score}, lastDamage: ${_this.lastDamage}, scoreAward: ${_this.scoreAward}, headshot: ${_this.headshot}, combatTextTime: ${_this.combatTextTime}, flashOpacity: ${_this.flashOpacity}, smokeOpacity: ${_this.smokeOpacity}, flashCount: ${_this.flashCount}, smokeCount: ${_this.smokeCount}, hits: ${_this.hits}, shots: ${_this.shots}, destroyed: ${_this.destroyed}, ammo: ${_this.ammo}, weapon: ${_this.weapon}, reloading: ${_this.reloading}, aiming: ${_this.aiming}, sliding: ${_this.sliding}, reloadProgress: ${_this.reloadProgress}, hitMarker: ${_this.hitMarker}, crosshairSpread: ${_this.crosshairSpread}, elapsed: ${_this.elapsed}, notice: ${_this.notice}, pickupPrompt: ${_this.pickupPrompt}, slots: ${_this.slots}, error: ${_this.error})';
}


}

/// @nodoc
abstract mixin class $TrainingStateCopyWith<$Res>  {
  factory $TrainingStateCopyWith(TrainingState value, $Res Function(TrainingState) _then) = _$TrainingStateCopyWithImpl;
@useResult
$Res call({
 GamePhase phase, int score, int lastDamage, int scoreAward, bool headshot, double combatTextTime, double flashOpacity, double smokeOpacity, int flashCount, int smokeCount, int hits, int shots, int destroyed, int ammo, WeaponType weapon, bool reloading, bool aiming, bool sliding, double reloadProgress, double hitMarker, double crosshairSpread, double elapsed, String notice, String pickupPrompt, List<String> slots, String? error
});




}
/// @nodoc
class _$TrainingStateCopyWithImpl<$Res>
    implements $TrainingStateCopyWith<$Res> {
  _$TrainingStateCopyWithImpl(this._self, this._then);

  final TrainingState _self;
  final $Res Function(TrainingState) _then;

/// Create a copy of TrainingState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? phase = null,Object? score = null,Object? lastDamage = null,Object? scoreAward = null,Object? headshot = null,Object? combatTextTime = null,Object? flashOpacity = null,Object? smokeOpacity = null,Object? flashCount = null,Object? smokeCount = null,Object? hits = null,Object? shots = null,Object? destroyed = null,Object? ammo = null,Object? weapon = null,Object? reloading = null,Object? aiming = null,Object? sliding = null,Object? reloadProgress = null,Object? hitMarker = null,Object? crosshairSpread = null,Object? elapsed = null,Object? notice = null,Object? pickupPrompt = null,Object? slots = null,Object? error = freezed,}) {
  return _then(TrainingState(
phase: null == phase ? _self.phase : phase // ignore: cast_nullable_to_non_nullable
as GamePhase,score: null == score ? _self.score : score // ignore: cast_nullable_to_non_nullable
as int,lastDamage: null == lastDamage ? _self.lastDamage : lastDamage // ignore: cast_nullable_to_non_nullable
as int,scoreAward: null == scoreAward ? _self.scoreAward : scoreAward // ignore: cast_nullable_to_non_nullable
as int,headshot: null == headshot ? _self.headshot : headshot // ignore: cast_nullable_to_non_nullable
as bool,combatTextTime: null == combatTextTime ? _self.combatTextTime : combatTextTime // ignore: cast_nullable_to_non_nullable
as double,flashOpacity: null == flashOpacity ? _self.flashOpacity : flashOpacity // ignore: cast_nullable_to_non_nullable
as double,smokeOpacity: null == smokeOpacity ? _self.smokeOpacity : smokeOpacity // ignore: cast_nullable_to_non_nullable
as double,flashCount: null == flashCount ? _self.flashCount : flashCount // ignore: cast_nullable_to_non_nullable
as int,smokeCount: null == smokeCount ? _self.smokeCount : smokeCount // ignore: cast_nullable_to_non_nullable
as int,hits: null == hits ? _self.hits : hits // ignore: cast_nullable_to_non_nullable
as int,shots: null == shots ? _self.shots : shots // ignore: cast_nullable_to_non_nullable
as int,destroyed: null == destroyed ? _self.destroyed : destroyed // ignore: cast_nullable_to_non_nullable
as int,ammo: null == ammo ? _self.ammo : ammo // ignore: cast_nullable_to_non_nullable
as int,weapon: null == weapon ? _self.weapon : weapon // ignore: cast_nullable_to_non_nullable
as WeaponType,reloading: null == reloading ? _self.reloading : reloading // ignore: cast_nullable_to_non_nullable
as bool,aiming: null == aiming ? _self.aiming : aiming // ignore: cast_nullable_to_non_nullable
as bool,sliding: null == sliding ? _self.sliding : sliding // ignore: cast_nullable_to_non_nullable
as bool,reloadProgress: null == reloadProgress ? _self.reloadProgress : reloadProgress // ignore: cast_nullable_to_non_nullable
as double,hitMarker: null == hitMarker ? _self.hitMarker : hitMarker // ignore: cast_nullable_to_non_nullable
as double,crosshairSpread: null == crosshairSpread ? _self.crosshairSpread : crosshairSpread // ignore: cast_nullable_to_non_nullable
as double,elapsed: null == elapsed ? _self.elapsed : elapsed // ignore: cast_nullable_to_non_nullable
as double,notice: null == notice ? _self.notice : notice // ignore: cast_nullable_to_non_nullable
as String,pickupPrompt: null == pickupPrompt ? _self.pickupPrompt : pickupPrompt // ignore: cast_nullable_to_non_nullable
as String,slots: null == slots ? _self.slots : slots // ignore: cast_nullable_to_non_nullable
as List<String>,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [TrainingState].
extension TrainingStatePatterns on TrainingState {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TrainingState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TrainingState() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TrainingState value)  $default,){
final _that = this;
switch (_that) {
case _TrainingState():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TrainingState value)?  $default,){
final _that = this;
switch (_that) {
case _TrainingState() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( GamePhase phase,  int score,  int lastDamage,  int scoreAward,  bool headshot,  double combatTextTime,  double flashOpacity,  double smokeOpacity,  int flashCount,  int smokeCount,  int hits,  int shots,  int destroyed,  int ammo,  WeaponType weapon,  bool reloading,  bool aiming,  bool sliding,  double reloadProgress,  double hitMarker,  double crosshairSpread,  double elapsed,  String notice,  String pickupPrompt,  List<String> slots,  String? error)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TrainingState() when $default != null:
return $default(_that.phase,_that.score,_that.lastDamage,_that.scoreAward,_that.headshot,_that.combatTextTime,_that.flashOpacity,_that.smokeOpacity,_that.flashCount,_that.smokeCount,_that.hits,_that.shots,_that.destroyed,_that.ammo,_that.weapon,_that.reloading,_that.aiming,_that.sliding,_that.reloadProgress,_that.hitMarker,_that.crosshairSpread,_that.elapsed,_that.notice,_that.pickupPrompt,_that.slots,_that.error);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( GamePhase phase,  int score,  int lastDamage,  int scoreAward,  bool headshot,  double combatTextTime,  double flashOpacity,  double smokeOpacity,  int flashCount,  int smokeCount,  int hits,  int shots,  int destroyed,  int ammo,  WeaponType weapon,  bool reloading,  bool aiming,  bool sliding,  double reloadProgress,  double hitMarker,  double crosshairSpread,  double elapsed,  String notice,  String pickupPrompt,  List<String> slots,  String? error)  $default,) {final _that = this;
switch (_that) {
case _TrainingState():
return $default(_that.phase,_that.score,_that.lastDamage,_that.scoreAward,_that.headshot,_that.combatTextTime,_that.flashOpacity,_that.smokeOpacity,_that.flashCount,_that.smokeCount,_that.hits,_that.shots,_that.destroyed,_that.ammo,_that.weapon,_that.reloading,_that.aiming,_that.sliding,_that.reloadProgress,_that.hitMarker,_that.crosshairSpread,_that.elapsed,_that.notice,_that.pickupPrompt,_that.slots,_that.error);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( GamePhase phase,  int score,  int lastDamage,  int scoreAward,  bool headshot,  double combatTextTime,  double flashOpacity,  double smokeOpacity,  int flashCount,  int smokeCount,  int hits,  int shots,  int destroyed,  int ammo,  WeaponType weapon,  bool reloading,  bool aiming,  bool sliding,  double reloadProgress,  double hitMarker,  double crosshairSpread,  double elapsed,  String notice,  String pickupPrompt,  List<String> slots,  String? error)?  $default,) {final _that = this;
switch (_that) {
case _TrainingState() when $default != null:
return $default(_that.phase,_that.score,_that.lastDamage,_that.scoreAward,_that.headshot,_that.combatTextTime,_that.flashOpacity,_that.smokeOpacity,_that.flashCount,_that.smokeCount,_that.hits,_that.shots,_that.destroyed,_that.ammo,_that.weapon,_that.reloading,_that.aiming,_that.sliding,_that.reloadProgress,_that.hitMarker,_that.crosshairSpread,_that.elapsed,_that.notice,_that.pickupPrompt,_that.slots,_that.error);case _:
  return null;

}
}

}

/// @nodoc


class _TrainingState implements TrainingState {
  const _TrainingState({this.phase = GamePhase.ready, this.score = 0, this.lastDamage = 0, this.scoreAward = 0, this.headshot = false, this.combatTextTime = 0, this.flashOpacity = 0, this.smokeOpacity = 0, this.flashCount = 2, this.smokeCount = 2, this.hits = 0, this.shots = 0, this.destroyed = 0, this.ammo = 30, this.weapon = WeaponType.rifle, this.reloading = false, this.aiming = false, this.sliding = false, this.reloadProgress = 0, this.hitMarker = 0, this.crosshairSpread = 0, this.elapsed = 0, this.notice = '', this.pickupPrompt = '',  List<String> slots = const ['M4A1', 'M1911'], this.error}): _slots = slots;
  

@override@JsonKey() final  GamePhase phase;
@override@JsonKey() final  int score;
@override@JsonKey() final  int lastDamage;
@override@JsonKey() final  int scoreAward;
@override@JsonKey() final  bool headshot;
@override@JsonKey() final  double combatTextTime;
@override@JsonKey() final  double flashOpacity;
@override@JsonKey() final  double smokeOpacity;
@override@JsonKey() final  int flashCount;
@override@JsonKey() final  int smokeCount;
@override@JsonKey() final  int hits;
@override@JsonKey() final  int shots;
@override@JsonKey() final  int destroyed;
@override@JsonKey() final  int ammo;
@override@JsonKey() final  WeaponType weapon;
@override@JsonKey() final  bool reloading;
@override@JsonKey() final  bool aiming;
@override@JsonKey() final  bool sliding;
@override@JsonKey() final  double reloadProgress;
@override@JsonKey() final  double hitMarker;
@override@JsonKey() final  double crosshairSpread;
@override@JsonKey() final  double elapsed;
@override@JsonKey() final  String notice;
@override@JsonKey() final  String pickupPrompt;
 final  List<String> _slots;
@override@JsonKey() List<String> get slots {
  if (_slots is EqualUnmodifiableListView) return _slots;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_slots);
}

@override final  String? error;

/// Create a copy of TrainingState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TrainingStateCopyWith<_TrainingState> get copyWith => __$TrainingStateCopyWithImpl<_TrainingState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TrainingState&&(identical(other.phase, phase) || other.phase == phase)&&(identical(other.score, score) || other.score == score)&&(identical(other.lastDamage, lastDamage) || other.lastDamage == lastDamage)&&(identical(other.scoreAward, scoreAward) || other.scoreAward == scoreAward)&&(identical(other.headshot, headshot) || other.headshot == headshot)&&(identical(other.combatTextTime, combatTextTime) || other.combatTextTime == combatTextTime)&&(identical(other.flashOpacity, flashOpacity) || other.flashOpacity == flashOpacity)&&(identical(other.smokeOpacity, smokeOpacity) || other.smokeOpacity == smokeOpacity)&&(identical(other.flashCount, flashCount) || other.flashCount == flashCount)&&(identical(other.smokeCount, smokeCount) || other.smokeCount == smokeCount)&&(identical(other.hits, hits) || other.hits == hits)&&(identical(other.shots, shots) || other.shots == shots)&&(identical(other.destroyed, destroyed) || other.destroyed == destroyed)&&(identical(other.ammo, ammo) || other.ammo == ammo)&&(identical(other.weapon, weapon) || other.weapon == weapon)&&(identical(other.reloading, reloading) || other.reloading == reloading)&&(identical(other.aiming, aiming) || other.aiming == aiming)&&(identical(other.sliding, sliding) || other.sliding == sliding)&&(identical(other.reloadProgress, reloadProgress) || other.reloadProgress == reloadProgress)&&(identical(other.hitMarker, hitMarker) || other.hitMarker == hitMarker)&&(identical(other.crosshairSpread, crosshairSpread) || other.crosshairSpread == crosshairSpread)&&(identical(other.elapsed, elapsed) || other.elapsed == elapsed)&&(identical(other.notice, notice) || other.notice == notice)&&(identical(other.pickupPrompt, pickupPrompt) || other.pickupPrompt == pickupPrompt)&&const DeepCollectionEquality().equals(other.slots, _slots)&&(identical(other.error, error) || other.error == error));
}


@override
int get hashCode {
    return Object.hashAll([runtimeType,phase,score,lastDamage,scoreAward,headshot,combatTextTime,flashOpacity,smokeOpacity,flashCount,smokeCount,hits,shots,destroyed,ammo,weapon,reloading,aiming,sliding,reloadProgress,hitMarker,crosshairSpread,elapsed,notice,pickupPrompt,const DeepCollectionEquality().hash(_slots),error]);
}

@override
String toString() {
    return 'TrainingState(phase: $phase, score: $score, lastDamage: $lastDamage, scoreAward: $scoreAward, headshot: $headshot, combatTextTime: $combatTextTime, flashOpacity: $flashOpacity, smokeOpacity: $smokeOpacity, flashCount: $flashCount, smokeCount: $smokeCount, hits: $hits, shots: $shots, destroyed: $destroyed, ammo: $ammo, weapon: $weapon, reloading: $reloading, aiming: $aiming, sliding: $sliding, reloadProgress: $reloadProgress, hitMarker: $hitMarker, crosshairSpread: $crosshairSpread, elapsed: $elapsed, notice: $notice, pickupPrompt: $pickupPrompt, slots: $slots, error: $error)';
}


}

/// @nodoc
abstract mixin class _$TrainingStateCopyWith<$Res> implements $TrainingStateCopyWith<$Res> {
  factory _$TrainingStateCopyWith(_TrainingState value, $Res Function(_TrainingState) _then) = __$TrainingStateCopyWithImpl;
@override @useResult
$Res call({
 GamePhase phase, int score, int lastDamage, int scoreAward, bool headshot, double combatTextTime, double flashOpacity, double smokeOpacity, int flashCount, int smokeCount, int hits, int shots, int destroyed, int ammo, WeaponType weapon, bool reloading, bool aiming, bool sliding, double reloadProgress, double hitMarker, double crosshairSpread, double elapsed, String notice, String pickupPrompt, List<String> slots, String? error
});




}
/// @nodoc
class __$TrainingStateCopyWithImpl<$Res>
    implements _$TrainingStateCopyWith<$Res> {
  __$TrainingStateCopyWithImpl(this._self, this._then);

  final _TrainingState _self;
  final $Res Function(_TrainingState) _then;

/// Create a copy of TrainingState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? phase = null,Object? score = null,Object? lastDamage = null,Object? scoreAward = null,Object? headshot = null,Object? combatTextTime = null,Object? flashOpacity = null,Object? smokeOpacity = null,Object? flashCount = null,Object? smokeCount = null,Object? hits = null,Object? shots = null,Object? destroyed = null,Object? ammo = null,Object? weapon = null,Object? reloading = null,Object? aiming = null,Object? sliding = null,Object? reloadProgress = null,Object? hitMarker = null,Object? crosshairSpread = null,Object? elapsed = null,Object? notice = null,Object? pickupPrompt = null,Object? slots = null,Object? error = freezed,}) {
  return _then(_TrainingState(
phase: null == phase ? _self.phase : phase // ignore: cast_nullable_to_non_nullable
as GamePhase,score: null == score ? _self.score : score // ignore: cast_nullable_to_non_nullable
as int,lastDamage: null == lastDamage ? _self.lastDamage : lastDamage // ignore: cast_nullable_to_non_nullable
as int,scoreAward: null == scoreAward ? _self.scoreAward : scoreAward // ignore: cast_nullable_to_non_nullable
as int,headshot: null == headshot ? _self.headshot : headshot // ignore: cast_nullable_to_non_nullable
as bool,combatTextTime: null == combatTextTime ? _self.combatTextTime : combatTextTime // ignore: cast_nullable_to_non_nullable
as double,flashOpacity: null == flashOpacity ? _self.flashOpacity : flashOpacity // ignore: cast_nullable_to_non_nullable
as double,smokeOpacity: null == smokeOpacity ? _self.smokeOpacity : smokeOpacity // ignore: cast_nullable_to_non_nullable
as double,flashCount: null == flashCount ? _self.flashCount : flashCount // ignore: cast_nullable_to_non_nullable
as int,smokeCount: null == smokeCount ? _self.smokeCount : smokeCount // ignore: cast_nullable_to_non_nullable
as int,hits: null == hits ? _self.hits : hits // ignore: cast_nullable_to_non_nullable
as int,shots: null == shots ? _self.shots : shots // ignore: cast_nullable_to_non_nullable
as int,destroyed: null == destroyed ? _self.destroyed : destroyed // ignore: cast_nullable_to_non_nullable
as int,ammo: null == ammo ? _self.ammo : ammo // ignore: cast_nullable_to_non_nullable
as int,weapon: null == weapon ? _self.weapon : weapon // ignore: cast_nullable_to_non_nullable
as WeaponType,reloading: null == reloading ? _self.reloading : reloading // ignore: cast_nullable_to_non_nullable
as bool,aiming: null == aiming ? _self.aiming : aiming // ignore: cast_nullable_to_non_nullable
as bool,sliding: null == sliding ? _self.sliding : sliding // ignore: cast_nullable_to_non_nullable
as bool,reloadProgress: null == reloadProgress ? _self.reloadProgress : reloadProgress // ignore: cast_nullable_to_non_nullable
as double,hitMarker: null == hitMarker ? _self.hitMarker : hitMarker // ignore: cast_nullable_to_non_nullable
as double,crosshairSpread: null == crosshairSpread ? _self.crosshairSpread : crosshairSpread // ignore: cast_nullable_to_non_nullable
as double,elapsed: null == elapsed ? _self.elapsed : elapsed // ignore: cast_nullable_to_non_nullable
as double,notice: null == notice ? _self.notice : notice // ignore: cast_nullable_to_non_nullable
as String,pickupPrompt: null == pickupPrompt ? _self.pickupPrompt : pickupPrompt // ignore: cast_nullable_to_non_nullable
as String,slots: null == slots ? _self._slots : slots // ignore: cast_nullable_to_non_nullable
as List<String>,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
