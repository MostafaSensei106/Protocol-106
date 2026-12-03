// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'lobby_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ServerHealth {

 String get status; int get tickRate; int get protocolVersion;
/// Create a copy of ServerHealth
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ServerHealthCopyWith<ServerHealth> get copyWith => _$ServerHealthCopyWithImpl<ServerHealth>(this as ServerHealth, _$identity);

  /// Serializes this ServerHealth to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as ServerHealth;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ServerHealth&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.tickRate, _this.tickRate) || other.tickRate == _this.tickRate)&&(identical(other.protocolVersion, _this.protocolVersion) || other.protocolVersion == _this.protocolVersion));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ServerHealth;
  return Object.hash(runtimeType,_this.status,_this.tickRate,_this.protocolVersion);
}

@override
String toString() {
  final _this = this as ServerHealth;
  return 'ServerHealth(status: ${_this.status}, tickRate: ${_this.tickRate}, protocolVersion: ${_this.protocolVersion})';
}


}

/// @nodoc
abstract mixin class $ServerHealthCopyWith<$Res>  {
  factory $ServerHealthCopyWith(ServerHealth value, $Res Function(ServerHealth) _then) = _$ServerHealthCopyWithImpl;
@useResult
$Res call({
 String status, int tickRate, int protocolVersion
});




}
/// @nodoc
class _$ServerHealthCopyWithImpl<$Res>
    implements $ServerHealthCopyWith<$Res> {
  _$ServerHealthCopyWithImpl(this._self, this._then);

  final ServerHealth _self;
  final $Res Function(ServerHealth) _then;

/// Create a copy of ServerHealth
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? status = null,Object? tickRate = null,Object? protocolVersion = null,}) {
  return _then(ServerHealth(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,tickRate: null == tickRate ? _self.tickRate : tickRate // ignore: cast_nullable_to_non_nullable
as int,protocolVersion: null == protocolVersion ? _self.protocolVersion : protocolVersion // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [ServerHealth].
extension ServerHealthPatterns on ServerHealth {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ServerHealth value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ServerHealth() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ServerHealth value)  $default,){
final _that = this;
switch (_that) {
case _ServerHealth():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ServerHealth value)?  $default,){
final _that = this;
switch (_that) {
case _ServerHealth() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String status,  int tickRate,  int protocolVersion)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ServerHealth() when $default != null:
return $default(_that.status,_that.tickRate,_that.protocolVersion);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String status,  int tickRate,  int protocolVersion)  $default,) {final _that = this;
switch (_that) {
case _ServerHealth():
return $default(_that.status,_that.tickRate,_that.protocolVersion);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String status,  int tickRate,  int protocolVersion)?  $default,) {final _that = this;
switch (_that) {
case _ServerHealth() when $default != null:
return $default(_that.status,_that.tickRate,_that.protocolVersion);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ServerHealth implements ServerHealth {
  const _ServerHealth({required this.status, required this.tickRate, required this.protocolVersion});
  factory _ServerHealth.fromJson(Map<String, dynamic> json) => _$ServerHealthFromJson(json);

@override final  String status;
@override final  int tickRate;
@override final  int protocolVersion;

/// Create a copy of ServerHealth
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ServerHealthCopyWith<_ServerHealth> get copyWith => __$ServerHealthCopyWithImpl<_ServerHealth>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ServerHealthToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ServerHealth&&(identical(other.status, status) || other.status == status)&&(identical(other.tickRate, tickRate) || other.tickRate == tickRate)&&(identical(other.protocolVersion, protocolVersion) || other.protocolVersion == protocolVersion));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,status,tickRate,protocolVersion);
}

@override
String toString() {
    return 'ServerHealth(status: $status, tickRate: $tickRate, protocolVersion: $protocolVersion)';
}


}

/// @nodoc
abstract mixin class _$ServerHealthCopyWith<$Res> implements $ServerHealthCopyWith<$Res> {
  factory _$ServerHealthCopyWith(_ServerHealth value, $Res Function(_ServerHealth) _then) = __$ServerHealthCopyWithImpl;
@override @useResult
$Res call({
 String status, int tickRate, int protocolVersion
});




}
/// @nodoc
class __$ServerHealthCopyWithImpl<$Res>
    implements _$ServerHealthCopyWith<$Res> {
  __$ServerHealthCopyWithImpl(this._self, this._then);

  final _ServerHealth _self;
  final $Res Function(_ServerHealth) _then;

/// Create a copy of ServerHealth
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? status = null,Object? tickRate = null,Object? protocolVersion = null,}) {
  return _then(_ServerHealth(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,tickRate: null == tickRate ? _self.tickRate : tickRate // ignore: cast_nullable_to_non_nullable
as int,protocolVersion: null == protocolVersion ? _self.protocolVersion : protocolVersion // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$RoomSummary {

 String get id; String get name; String get mapName; int get players; int get bots; int get maxPlayers; String get mode;
/// Create a copy of RoomSummary
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RoomSummaryCopyWith<RoomSummary> get copyWith => _$RoomSummaryCopyWithImpl<RoomSummary>(this as RoomSummary, _$identity);

  /// Serializes this RoomSummary to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as RoomSummary;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RoomSummary&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.mapName, _this.mapName) || other.mapName == _this.mapName)&&(identical(other.players, _this.players) || other.players == _this.players)&&(identical(other.bots, _this.bots) || other.bots == _this.bots)&&(identical(other.maxPlayers, _this.maxPlayers) || other.maxPlayers == _this.maxPlayers)&&(identical(other.mode, _this.mode) || other.mode == _this.mode));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as RoomSummary;
  return Object.hash(runtimeType,_this.id,_this.name,_this.mapName,_this.players,_this.bots,_this.maxPlayers,_this.mode);
}

@override
String toString() {
  final _this = this as RoomSummary;
  return 'RoomSummary(id: ${_this.id}, name: ${_this.name}, mapName: ${_this.mapName}, players: ${_this.players}, bots: ${_this.bots}, maxPlayers: ${_this.maxPlayers}, mode: ${_this.mode})';
}


}

/// @nodoc
abstract mixin class $RoomSummaryCopyWith<$Res>  {
  factory $RoomSummaryCopyWith(RoomSummary value, $Res Function(RoomSummary) _then) = _$RoomSummaryCopyWithImpl;
@useResult
$Res call({
 String id, String name, String mapName, int players, int bots, int maxPlayers, String mode
});




}
/// @nodoc
class _$RoomSummaryCopyWithImpl<$Res>
    implements $RoomSummaryCopyWith<$Res> {
  _$RoomSummaryCopyWithImpl(this._self, this._then);

  final RoomSummary _self;
  final $Res Function(RoomSummary) _then;

/// Create a copy of RoomSummary
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? mapName = null,Object? players = null,Object? bots = null,Object? maxPlayers = null,Object? mode = null,}) {
  return _then(RoomSummary(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,mapName: null == mapName ? _self.mapName : mapName // ignore: cast_nullable_to_non_nullable
as String,players: null == players ? _self.players : players // ignore: cast_nullable_to_non_nullable
as int,bots: null == bots ? _self.bots : bots // ignore: cast_nullable_to_non_nullable
as int,maxPlayers: null == maxPlayers ? _self.maxPlayers : maxPlayers // ignore: cast_nullable_to_non_nullable
as int,mode: null == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [RoomSummary].
extension RoomSummaryPatterns on RoomSummary {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RoomSummary value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RoomSummary() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RoomSummary value)  $default,){
final _that = this;
switch (_that) {
case _RoomSummary():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RoomSummary value)?  $default,){
final _that = this;
switch (_that) {
case _RoomSummary() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  String mapName,  int players,  int bots,  int maxPlayers,  String mode)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RoomSummary() when $default != null:
return $default(_that.id,_that.name,_that.mapName,_that.players,_that.bots,_that.maxPlayers,_that.mode);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  String mapName,  int players,  int bots,  int maxPlayers,  String mode)  $default,) {final _that = this;
switch (_that) {
case _RoomSummary():
return $default(_that.id,_that.name,_that.mapName,_that.players,_that.bots,_that.maxPlayers,_that.mode);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  String mapName,  int players,  int bots,  int maxPlayers,  String mode)?  $default,) {final _that = this;
switch (_that) {
case _RoomSummary() when $default != null:
return $default(_that.id,_that.name,_that.mapName,_that.players,_that.bots,_that.maxPlayers,_that.mode);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _RoomSummary implements RoomSummary {
  const _RoomSummary({required this.id, required this.name, required this.mapName, required this.players, required this.bots, required this.maxPlayers, required this.mode});
  factory _RoomSummary.fromJson(Map<String, dynamic> json) => _$RoomSummaryFromJson(json);

@override final  String id;
@override final  String name;
@override final  String mapName;
@override final  int players;
@override final  int bots;
@override final  int maxPlayers;
@override final  String mode;

/// Create a copy of RoomSummary
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RoomSummaryCopyWith<_RoomSummary> get copyWith => __$RoomSummaryCopyWithImpl<_RoomSummary>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RoomSummaryToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _RoomSummary&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.mapName, mapName) || other.mapName == mapName)&&(identical(other.players, players) || other.players == players)&&(identical(other.bots, bots) || other.bots == bots)&&(identical(other.maxPlayers, maxPlayers) || other.maxPlayers == maxPlayers)&&(identical(other.mode, mode) || other.mode == mode));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,name,mapName,players,bots,maxPlayers,mode);
}

@override
String toString() {
    return 'RoomSummary(id: $id, name: $name, mapName: $mapName, players: $players, bots: $bots, maxPlayers: $maxPlayers, mode: $mode)';
}


}

/// @nodoc
abstract mixin class _$RoomSummaryCopyWith<$Res> implements $RoomSummaryCopyWith<$Res> {
  factory _$RoomSummaryCopyWith(_RoomSummary value, $Res Function(_RoomSummary) _then) = __$RoomSummaryCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String mapName, int players, int bots, int maxPlayers, String mode
});




}
/// @nodoc
class __$RoomSummaryCopyWithImpl<$Res>
    implements _$RoomSummaryCopyWith<$Res> {
  __$RoomSummaryCopyWithImpl(this._self, this._then);

  final _RoomSummary _self;
  final $Res Function(_RoomSummary) _then;

/// Create a copy of RoomSummary
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? mapName = null,Object? players = null,Object? bots = null,Object? maxPlayers = null,Object? mode = null,}) {
  return _then(_RoomSummary(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,mapName: null == mapName ? _self.mapName : mapName // ignore: cast_nullable_to_non_nullable
as String,players: null == players ? _self.players : players // ignore: cast_nullable_to_non_nullable
as int,bots: null == bots ? _self.bots : bots // ignore: cast_nullable_to_non_nullable
as int,maxPlayers: null == maxPlayers ? _self.maxPlayers : maxPlayers // ignore: cast_nullable_to_non_nullable
as int,mode: null == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$CreateRoomRequest {

 String get name; String get mode; String get mapName; bool get friendlyFire; bool get infiniteMoney;
/// Create a copy of CreateRoomRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CreateRoomRequestCopyWith<CreateRoomRequest> get copyWith => _$CreateRoomRequestCopyWithImpl<CreateRoomRequest>(this as CreateRoomRequest, _$identity);

  /// Serializes this CreateRoomRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as CreateRoomRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CreateRoomRequest&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.mode, _this.mode) || other.mode == _this.mode)&&(identical(other.mapName, _this.mapName) || other.mapName == _this.mapName)&&(identical(other.friendlyFire, _this.friendlyFire) || other.friendlyFire == _this.friendlyFire)&&(identical(other.infiniteMoney, _this.infiniteMoney) || other.infiniteMoney == _this.infiniteMoney));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CreateRoomRequest;
  return Object.hash(runtimeType,_this.name,_this.mode,_this.mapName,_this.friendlyFire,_this.infiniteMoney);
}

@override
String toString() {
  final _this = this as CreateRoomRequest;
  return 'CreateRoomRequest(name: ${_this.name}, mode: ${_this.mode}, mapName: ${_this.mapName}, friendlyFire: ${_this.friendlyFire}, infiniteMoney: ${_this.infiniteMoney})';
}


}

/// @nodoc
abstract mixin class $CreateRoomRequestCopyWith<$Res>  {
  factory $CreateRoomRequestCopyWith(CreateRoomRequest value, $Res Function(CreateRoomRequest) _then) = _$CreateRoomRequestCopyWithImpl;
@useResult
$Res call({
 String name, String mode, String mapName, bool friendlyFire, bool infiniteMoney
});




}
/// @nodoc
class _$CreateRoomRequestCopyWithImpl<$Res>
    implements $CreateRoomRequestCopyWith<$Res> {
  _$CreateRoomRequestCopyWithImpl(this._self, this._then);

  final CreateRoomRequest _self;
  final $Res Function(CreateRoomRequest) _then;

/// Create a copy of CreateRoomRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,Object? mode = null,Object? mapName = null,Object? friendlyFire = null,Object? infiniteMoney = null,}) {
  return _then(CreateRoomRequest(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,mode: null == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as String,mapName: null == mapName ? _self.mapName : mapName // ignore: cast_nullable_to_non_nullable
as String,friendlyFire: null == friendlyFire ? _self.friendlyFire : friendlyFire // ignore: cast_nullable_to_non_nullable
as bool,infiniteMoney: null == infiniteMoney ? _self.infiniteMoney : infiniteMoney // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [CreateRoomRequest].
extension CreateRoomRequestPatterns on CreateRoomRequest {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CreateRoomRequest value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CreateRoomRequest() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CreateRoomRequest value)  $default,){
final _that = this;
switch (_that) {
case _CreateRoomRequest():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CreateRoomRequest value)?  $default,){
final _that = this;
switch (_that) {
case _CreateRoomRequest() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String name,  String mode,  String mapName,  bool friendlyFire,  bool infiniteMoney)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CreateRoomRequest() when $default != null:
return $default(_that.name,_that.mode,_that.mapName,_that.friendlyFire,_that.infiniteMoney);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String name,  String mode,  String mapName,  bool friendlyFire,  bool infiniteMoney)  $default,) {final _that = this;
switch (_that) {
case _CreateRoomRequest():
return $default(_that.name,_that.mode,_that.mapName,_that.friendlyFire,_that.infiniteMoney);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String name,  String mode,  String mapName,  bool friendlyFire,  bool infiniteMoney)?  $default,) {final _that = this;
switch (_that) {
case _CreateRoomRequest() when $default != null:
return $default(_that.name,_that.mode,_that.mapName,_that.friendlyFire,_that.infiniteMoney);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CreateRoomRequest implements CreateRoomRequest {
  const _CreateRoomRequest({this.name = 'Training', this.mode = 'training', this.mapName = 'training', this.friendlyFire = false, this.infiniteMoney = true});
  factory _CreateRoomRequest.fromJson(Map<String, dynamic> json) => _$CreateRoomRequestFromJson(json);

@override@JsonKey() final  String name;
@override@JsonKey() final  String mode;
@override@JsonKey() final  String mapName;
@override@JsonKey() final  bool friendlyFire;
@override@JsonKey() final  bool infiniteMoney;

/// Create a copy of CreateRoomRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CreateRoomRequestCopyWith<_CreateRoomRequest> get copyWith => __$CreateRoomRequestCopyWithImpl<_CreateRoomRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CreateRoomRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CreateRoomRequest&&(identical(other.name, name) || other.name == name)&&(identical(other.mode, mode) || other.mode == mode)&&(identical(other.mapName, mapName) || other.mapName == mapName)&&(identical(other.friendlyFire, friendlyFire) || other.friendlyFire == friendlyFire)&&(identical(other.infiniteMoney, infiniteMoney) || other.infiniteMoney == infiniteMoney));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,name,mode,mapName,friendlyFire,infiniteMoney);
}

@override
String toString() {
    return 'CreateRoomRequest(name: $name, mode: $mode, mapName: $mapName, friendlyFire: $friendlyFire, infiniteMoney: $infiniteMoney)';
}


}

/// @nodoc
abstract mixin class _$CreateRoomRequestCopyWith<$Res> implements $CreateRoomRequestCopyWith<$Res> {
  factory _$CreateRoomRequestCopyWith(_CreateRoomRequest value, $Res Function(_CreateRoomRequest) _then) = __$CreateRoomRequestCopyWithImpl;
@override @useResult
$Res call({
 String name, String mode, String mapName, bool friendlyFire, bool infiniteMoney
});




}
/// @nodoc
class __$CreateRoomRequestCopyWithImpl<$Res>
    implements _$CreateRoomRequestCopyWith<$Res> {
  __$CreateRoomRequestCopyWithImpl(this._self, this._then);

  final _CreateRoomRequest _self;
  final $Res Function(_CreateRoomRequest) _then;

/// Create a copy of CreateRoomRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? name = null,Object? mode = null,Object? mapName = null,Object? friendlyFire = null,Object? infiniteMoney = null,}) {
  return _then(_CreateRoomRequest(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,mode: null == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as String,mapName: null == mapName ? _self.mapName : mapName // ignore: cast_nullable_to_non_nullable
as String,friendlyFire: null == friendlyFire ? _self.friendlyFire : friendlyFire // ignore: cast_nullable_to_non_nullable
as bool,infiniteMoney: null == infiniteMoney ? _self.infiniteMoney : infiniteMoney // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}


/// @nodoc
mixin _$CreatedRoom {

 String get id; String get name; String get mapName;
/// Create a copy of CreatedRoom
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CreatedRoomCopyWith<CreatedRoom> get copyWith => _$CreatedRoomCopyWithImpl<CreatedRoom>(this as CreatedRoom, _$identity);

  /// Serializes this CreatedRoom to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as CreatedRoom;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CreatedRoom&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.mapName, _this.mapName) || other.mapName == _this.mapName));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CreatedRoom;
  return Object.hash(runtimeType,_this.id,_this.name,_this.mapName);
}

@override
String toString() {
  final _this = this as CreatedRoom;
  return 'CreatedRoom(id: ${_this.id}, name: ${_this.name}, mapName: ${_this.mapName})';
}


}

/// @nodoc
abstract mixin class $CreatedRoomCopyWith<$Res>  {
  factory $CreatedRoomCopyWith(CreatedRoom value, $Res Function(CreatedRoom) _then) = _$CreatedRoomCopyWithImpl;
@useResult
$Res call({
 String id, String name, String mapName
});




}
/// @nodoc
class _$CreatedRoomCopyWithImpl<$Res>
    implements $CreatedRoomCopyWith<$Res> {
  _$CreatedRoomCopyWithImpl(this._self, this._then);

  final CreatedRoom _self;
  final $Res Function(CreatedRoom) _then;

/// Create a copy of CreatedRoom
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? mapName = null,}) {
  return _then(CreatedRoom(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,mapName: null == mapName ? _self.mapName : mapName // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [CreatedRoom].
extension CreatedRoomPatterns on CreatedRoom {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CreatedRoom value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CreatedRoom() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CreatedRoom value)  $default,){
final _that = this;
switch (_that) {
case _CreatedRoom():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CreatedRoom value)?  $default,){
final _that = this;
switch (_that) {
case _CreatedRoom() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  String mapName)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CreatedRoom() when $default != null:
return $default(_that.id,_that.name,_that.mapName);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  String mapName)  $default,) {final _that = this;
switch (_that) {
case _CreatedRoom():
return $default(_that.id,_that.name,_that.mapName);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  String mapName)?  $default,) {final _that = this;
switch (_that) {
case _CreatedRoom() when $default != null:
return $default(_that.id,_that.name,_that.mapName);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CreatedRoom implements CreatedRoom {
  const _CreatedRoom({required this.id, required this.name, required this.mapName});
  factory _CreatedRoom.fromJson(Map<String, dynamic> json) => _$CreatedRoomFromJson(json);

@override final  String id;
@override final  String name;
@override final  String mapName;

/// Create a copy of CreatedRoom
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CreatedRoomCopyWith<_CreatedRoom> get copyWith => __$CreatedRoomCopyWithImpl<_CreatedRoom>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CreatedRoomToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CreatedRoom&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.mapName, mapName) || other.mapName == mapName));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,name,mapName);
}

@override
String toString() {
    return 'CreatedRoom(id: $id, name: $name, mapName: $mapName)';
}


}

/// @nodoc
abstract mixin class _$CreatedRoomCopyWith<$Res> implements $CreatedRoomCopyWith<$Res> {
  factory _$CreatedRoomCopyWith(_CreatedRoom value, $Res Function(_CreatedRoom) _then) = __$CreatedRoomCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String mapName
});




}
/// @nodoc
class __$CreatedRoomCopyWithImpl<$Res>
    implements _$CreatedRoomCopyWith<$Res> {
  __$CreatedRoomCopyWithImpl(this._self, this._then);

  final _CreatedRoom _self;
  final $Res Function(_CreatedRoom) _then;

/// Create a copy of CreatedRoom
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? mapName = null,}) {
  return _then(_CreatedRoom(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,mapName: null == mapName ? _self.mapName : mapName // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
