// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'game_settings.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$GameSettings {

 double get sensitivity; double get volume; double get fieldOfView; bool get invertY; bool get smoothLook; double get adsSensitivityScale; bool get toggleAim; bool get toggleCrouch; Map<String, int> get keyBindings; GraphicsPreset get graphicsPreset; double get renderScale; EdgeSmoothing get smoothing; bool get shadows; bool get ambientOcclusion; double get aoIntensity; double get aoRadius; bool get contactShadows; bool get screenReflections; bool get globalIllumination; double get reflectionIntensity; bool get bloom; bool get adaptiveQuality; int get frameRateLimit; int get lightingVersion; bool get autoExposure; bool get volumetricFog; double get exposure; SkyPreset get skyPreset; double get timeOfDay; bool get dayCycle; double get dayMinutes; double get cloudSpeed; bool get fogEnabled; double get fogDensity; double get fogStart; double get fogHeightFalloff; double get fogSunScatter; FogTint get fogTint; double get environmentLight; double get sunLight; double get bloomIntensity; double get contrast; double get saturation; double get temperature; double get effectsVolume; double get footstepsVolume; double get announcerVolume; bool get announcerEnabled; double get ambientVolume; double get uiVolume; double get weaponSway; double get crosshairScale; bool get hitMarkers;
/// Create a copy of GameSettings
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GameSettingsCopyWith<GameSettings> get copyWith => _$GameSettingsCopyWithImpl<GameSettings>(this as GameSettings, _$identity);

  /// Serializes this GameSettings to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as GameSettings;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GameSettings&&(identical(other.sensitivity, _this.sensitivity) || other.sensitivity == _this.sensitivity)&&(identical(other.volume, _this.volume) || other.volume == _this.volume)&&(identical(other.fieldOfView, _this.fieldOfView) || other.fieldOfView == _this.fieldOfView)&&(identical(other.invertY, _this.invertY) || other.invertY == _this.invertY)&&(identical(other.smoothLook, _this.smoothLook) || other.smoothLook == _this.smoothLook)&&(identical(other.adsSensitivityScale, _this.adsSensitivityScale) || other.adsSensitivityScale == _this.adsSensitivityScale)&&(identical(other.toggleAim, _this.toggleAim) || other.toggleAim == _this.toggleAim)&&(identical(other.toggleCrouch, _this.toggleCrouch) || other.toggleCrouch == _this.toggleCrouch)&&const DeepCollectionEquality().equals(other.keyBindings, _this.keyBindings)&&(identical(other.graphicsPreset, _this.graphicsPreset) || other.graphicsPreset == _this.graphicsPreset)&&(identical(other.renderScale, _this.renderScale) || other.renderScale == _this.renderScale)&&(identical(other.smoothing, _this.smoothing) || other.smoothing == _this.smoothing)&&(identical(other.shadows, _this.shadows) || other.shadows == _this.shadows)&&(identical(other.ambientOcclusion, _this.ambientOcclusion) || other.ambientOcclusion == _this.ambientOcclusion)&&(identical(other.aoIntensity, _this.aoIntensity) || other.aoIntensity == _this.aoIntensity)&&(identical(other.aoRadius, _this.aoRadius) || other.aoRadius == _this.aoRadius)&&(identical(other.contactShadows, _this.contactShadows) || other.contactShadows == _this.contactShadows)&&(identical(other.screenReflections, _this.screenReflections) || other.screenReflections == _this.screenReflections)&&(identical(other.globalIllumination, _this.globalIllumination) || other.globalIllumination == _this.globalIllumination)&&(identical(other.reflectionIntensity, _this.reflectionIntensity) || other.reflectionIntensity == _this.reflectionIntensity)&&(identical(other.bloom, _this.bloom) || other.bloom == _this.bloom)&&(identical(other.adaptiveQuality, _this.adaptiveQuality) || other.adaptiveQuality == _this.adaptiveQuality)&&(identical(other.frameRateLimit, _this.frameRateLimit) || other.frameRateLimit == _this.frameRateLimit)&&(identical(other.lightingVersion, _this.lightingVersion) || other.lightingVersion == _this.lightingVersion)&&(identical(other.autoExposure, _this.autoExposure) || other.autoExposure == _this.autoExposure)&&(identical(other.volumetricFog, _this.volumetricFog) || other.volumetricFog == _this.volumetricFog)&&(identical(other.exposure, _this.exposure) || other.exposure == _this.exposure)&&(identical(other.skyPreset, _this.skyPreset) || other.skyPreset == _this.skyPreset)&&(identical(other.timeOfDay, _this.timeOfDay) || other.timeOfDay == _this.timeOfDay)&&(identical(other.dayCycle, _this.dayCycle) || other.dayCycle == _this.dayCycle)&&(identical(other.dayMinutes, _this.dayMinutes) || other.dayMinutes == _this.dayMinutes)&&(identical(other.cloudSpeed, _this.cloudSpeed) || other.cloudSpeed == _this.cloudSpeed)&&(identical(other.fogEnabled, _this.fogEnabled) || other.fogEnabled == _this.fogEnabled)&&(identical(other.fogDensity, _this.fogDensity) || other.fogDensity == _this.fogDensity)&&(identical(other.fogStart, _this.fogStart) || other.fogStart == _this.fogStart)&&(identical(other.fogHeightFalloff, _this.fogHeightFalloff) || other.fogHeightFalloff == _this.fogHeightFalloff)&&(identical(other.fogSunScatter, _this.fogSunScatter) || other.fogSunScatter == _this.fogSunScatter)&&(identical(other.fogTint, _this.fogTint) || other.fogTint == _this.fogTint)&&(identical(other.environmentLight, _this.environmentLight) || other.environmentLight == _this.environmentLight)&&(identical(other.sunLight, _this.sunLight) || other.sunLight == _this.sunLight)&&(identical(other.bloomIntensity, _this.bloomIntensity) || other.bloomIntensity == _this.bloomIntensity)&&(identical(other.contrast, _this.contrast) || other.contrast == _this.contrast)&&(identical(other.saturation, _this.saturation) || other.saturation == _this.saturation)&&(identical(other.temperature, _this.temperature) || other.temperature == _this.temperature)&&(identical(other.effectsVolume, _this.effectsVolume) || other.effectsVolume == _this.effectsVolume)&&(identical(other.footstepsVolume, _this.footstepsVolume) || other.footstepsVolume == _this.footstepsVolume)&&(identical(other.announcerVolume, _this.announcerVolume) || other.announcerVolume == _this.announcerVolume)&&(identical(other.announcerEnabled, _this.announcerEnabled) || other.announcerEnabled == _this.announcerEnabled)&&(identical(other.ambientVolume, _this.ambientVolume) || other.ambientVolume == _this.ambientVolume)&&(identical(other.uiVolume, _this.uiVolume) || other.uiVolume == _this.uiVolume)&&(identical(other.weaponSway, _this.weaponSway) || other.weaponSway == _this.weaponSway)&&(identical(other.crosshairScale, _this.crosshairScale) || other.crosshairScale == _this.crosshairScale)&&(identical(other.hitMarkers, _this.hitMarkers) || other.hitMarkers == _this.hitMarkers));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as GameSettings;
  return Object.hashAll([runtimeType,_this.sensitivity,_this.volume,_this.fieldOfView,_this.invertY,_this.smoothLook,_this.adsSensitivityScale,_this.toggleAim,_this.toggleCrouch,const DeepCollectionEquality().hash(_this.keyBindings),_this.graphicsPreset,_this.renderScale,_this.smoothing,_this.shadows,_this.ambientOcclusion,_this.aoIntensity,_this.aoRadius,_this.contactShadows,_this.screenReflections,_this.globalIllumination,_this.reflectionIntensity,_this.bloom,_this.adaptiveQuality,_this.frameRateLimit,_this.lightingVersion,_this.autoExposure,_this.volumetricFog,_this.exposure,_this.skyPreset,_this.timeOfDay,_this.dayCycle,_this.dayMinutes,_this.cloudSpeed,_this.fogEnabled,_this.fogDensity,_this.fogStart,_this.fogHeightFalloff,_this.fogSunScatter,_this.fogTint,_this.environmentLight,_this.sunLight,_this.bloomIntensity,_this.contrast,_this.saturation,_this.temperature,_this.effectsVolume,_this.footstepsVolume,_this.announcerVolume,_this.announcerEnabled,_this.ambientVolume,_this.uiVolume,_this.weaponSway,_this.crosshairScale,_this.hitMarkers]);
}

@override
String toString() {
  final _this = this as GameSettings;
  return 'GameSettings(sensitivity: ${_this.sensitivity}, volume: ${_this.volume}, fieldOfView: ${_this.fieldOfView}, invertY: ${_this.invertY}, smoothLook: ${_this.smoothLook}, adsSensitivityScale: ${_this.adsSensitivityScale}, toggleAim: ${_this.toggleAim}, toggleCrouch: ${_this.toggleCrouch}, keyBindings: ${_this.keyBindings}, graphicsPreset: ${_this.graphicsPreset}, renderScale: ${_this.renderScale}, smoothing: ${_this.smoothing}, shadows: ${_this.shadows}, ambientOcclusion: ${_this.ambientOcclusion}, aoIntensity: ${_this.aoIntensity}, aoRadius: ${_this.aoRadius}, contactShadows: ${_this.contactShadows}, screenReflections: ${_this.screenReflections}, globalIllumination: ${_this.globalIllumination}, reflectionIntensity: ${_this.reflectionIntensity}, bloom: ${_this.bloom}, adaptiveQuality: ${_this.adaptiveQuality}, frameRateLimit: ${_this.frameRateLimit}, lightingVersion: ${_this.lightingVersion}, autoExposure: ${_this.autoExposure}, volumetricFog: ${_this.volumetricFog}, exposure: ${_this.exposure}, skyPreset: ${_this.skyPreset}, timeOfDay: ${_this.timeOfDay}, dayCycle: ${_this.dayCycle}, dayMinutes: ${_this.dayMinutes}, cloudSpeed: ${_this.cloudSpeed}, fogEnabled: ${_this.fogEnabled}, fogDensity: ${_this.fogDensity}, fogStart: ${_this.fogStart}, fogHeightFalloff: ${_this.fogHeightFalloff}, fogSunScatter: ${_this.fogSunScatter}, fogTint: ${_this.fogTint}, environmentLight: ${_this.environmentLight}, sunLight: ${_this.sunLight}, bloomIntensity: ${_this.bloomIntensity}, contrast: ${_this.contrast}, saturation: ${_this.saturation}, temperature: ${_this.temperature}, effectsVolume: ${_this.effectsVolume}, footstepsVolume: ${_this.footstepsVolume}, announcerVolume: ${_this.announcerVolume}, announcerEnabled: ${_this.announcerEnabled}, ambientVolume: ${_this.ambientVolume}, uiVolume: ${_this.uiVolume}, weaponSway: ${_this.weaponSway}, crosshairScale: ${_this.crosshairScale}, hitMarkers: ${_this.hitMarkers})';
}


}

/// @nodoc
abstract mixin class $GameSettingsCopyWith<$Res>  {
  factory $GameSettingsCopyWith(GameSettings value, $Res Function(GameSettings) _then) = _$GameSettingsCopyWithImpl;
@useResult
$Res call({
 double sensitivity, double volume, double fieldOfView, bool invertY, bool smoothLook, double adsSensitivityScale, bool toggleAim, bool toggleCrouch, Map<String, int> keyBindings, GraphicsPreset graphicsPreset, double renderScale, EdgeSmoothing smoothing, bool shadows, bool ambientOcclusion, double aoIntensity, double aoRadius, bool contactShadows, bool screenReflections, bool globalIllumination, double reflectionIntensity, bool bloom, bool adaptiveQuality, int frameRateLimit, int lightingVersion, bool autoExposure, bool volumetricFog, double exposure, SkyPreset skyPreset, double timeOfDay, bool dayCycle, double dayMinutes, double cloudSpeed, bool fogEnabled, double fogDensity, double fogStart, double fogHeightFalloff, double fogSunScatter, FogTint fogTint, double environmentLight, double sunLight, double bloomIntensity, double contrast, double saturation, double temperature, double effectsVolume, double footstepsVolume, double announcerVolume, bool announcerEnabled, double ambientVolume, double uiVolume, double weaponSway, double crosshairScale, bool hitMarkers
});




}
/// @nodoc
class _$GameSettingsCopyWithImpl<$Res>
    implements $GameSettingsCopyWith<$Res> {
  _$GameSettingsCopyWithImpl(this._self, this._then);

  final GameSettings _self;
  final $Res Function(GameSettings) _then;

/// Create a copy of GameSettings
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? sensitivity = null,Object? volume = null,Object? fieldOfView = null,Object? invertY = null,Object? smoothLook = null,Object? adsSensitivityScale = null,Object? toggleAim = null,Object? toggleCrouch = null,Object? keyBindings = null,Object? graphicsPreset = null,Object? renderScale = null,Object? smoothing = null,Object? shadows = null,Object? ambientOcclusion = null,Object? aoIntensity = null,Object? aoRadius = null,Object? contactShadows = null,Object? screenReflections = null,Object? globalIllumination = null,Object? reflectionIntensity = null,Object? bloom = null,Object? adaptiveQuality = null,Object? frameRateLimit = null,Object? lightingVersion = null,Object? autoExposure = null,Object? volumetricFog = null,Object? exposure = null,Object? skyPreset = null,Object? timeOfDay = null,Object? dayCycle = null,Object? dayMinutes = null,Object? cloudSpeed = null,Object? fogEnabled = null,Object? fogDensity = null,Object? fogStart = null,Object? fogHeightFalloff = null,Object? fogSunScatter = null,Object? fogTint = null,Object? environmentLight = null,Object? sunLight = null,Object? bloomIntensity = null,Object? contrast = null,Object? saturation = null,Object? temperature = null,Object? effectsVolume = null,Object? footstepsVolume = null,Object? announcerVolume = null,Object? announcerEnabled = null,Object? ambientVolume = null,Object? uiVolume = null,Object? weaponSway = null,Object? crosshairScale = null,Object? hitMarkers = null,}) {
  return _then(GameSettings(
sensitivity: null == sensitivity ? _self.sensitivity : sensitivity // ignore: cast_nullable_to_non_nullable
as double,volume: null == volume ? _self.volume : volume // ignore: cast_nullable_to_non_nullable
as double,fieldOfView: null == fieldOfView ? _self.fieldOfView : fieldOfView // ignore: cast_nullable_to_non_nullable
as double,invertY: null == invertY ? _self.invertY : invertY // ignore: cast_nullable_to_non_nullable
as bool,smoothLook: null == smoothLook ? _self.smoothLook : smoothLook // ignore: cast_nullable_to_non_nullable
as bool,adsSensitivityScale: null == adsSensitivityScale ? _self.adsSensitivityScale : adsSensitivityScale // ignore: cast_nullable_to_non_nullable
as double,toggleAim: null == toggleAim ? _self.toggleAim : toggleAim // ignore: cast_nullable_to_non_nullable
as bool,toggleCrouch: null == toggleCrouch ? _self.toggleCrouch : toggleCrouch // ignore: cast_nullable_to_non_nullable
as bool,keyBindings: null == keyBindings ? _self.keyBindings : keyBindings // ignore: cast_nullable_to_non_nullable
as Map<String, int>,graphicsPreset: null == graphicsPreset ? _self.graphicsPreset : graphicsPreset // ignore: cast_nullable_to_non_nullable
as GraphicsPreset,renderScale: null == renderScale ? _self.renderScale : renderScale // ignore: cast_nullable_to_non_nullable
as double,smoothing: null == smoothing ? _self.smoothing : smoothing // ignore: cast_nullable_to_non_nullable
as EdgeSmoothing,shadows: null == shadows ? _self.shadows : shadows // ignore: cast_nullable_to_non_nullable
as bool,ambientOcclusion: null == ambientOcclusion ? _self.ambientOcclusion : ambientOcclusion // ignore: cast_nullable_to_non_nullable
as bool,aoIntensity: null == aoIntensity ? _self.aoIntensity : aoIntensity // ignore: cast_nullable_to_non_nullable
as double,aoRadius: null == aoRadius ? _self.aoRadius : aoRadius // ignore: cast_nullable_to_non_nullable
as double,contactShadows: null == contactShadows ? _self.contactShadows : contactShadows // ignore: cast_nullable_to_non_nullable
as bool,screenReflections: null == screenReflections ? _self.screenReflections : screenReflections // ignore: cast_nullable_to_non_nullable
as bool,globalIllumination: null == globalIllumination ? _self.globalIllumination : globalIllumination // ignore: cast_nullable_to_non_nullable
as bool,reflectionIntensity: null == reflectionIntensity ? _self.reflectionIntensity : reflectionIntensity // ignore: cast_nullable_to_non_nullable
as double,bloom: null == bloom ? _self.bloom : bloom // ignore: cast_nullable_to_non_nullable
as bool,adaptiveQuality: null == adaptiveQuality ? _self.adaptiveQuality : adaptiveQuality // ignore: cast_nullable_to_non_nullable
as bool,frameRateLimit: null == frameRateLimit ? _self.frameRateLimit : frameRateLimit // ignore: cast_nullable_to_non_nullable
as int,lightingVersion: null == lightingVersion ? _self.lightingVersion : lightingVersion // ignore: cast_nullable_to_non_nullable
as int,autoExposure: null == autoExposure ? _self.autoExposure : autoExposure // ignore: cast_nullable_to_non_nullable
as bool,volumetricFog: null == volumetricFog ? _self.volumetricFog : volumetricFog // ignore: cast_nullable_to_non_nullable
as bool,exposure: null == exposure ? _self.exposure : exposure // ignore: cast_nullable_to_non_nullable
as double,skyPreset: null == skyPreset ? _self.skyPreset : skyPreset // ignore: cast_nullable_to_non_nullable
as SkyPreset,timeOfDay: null == timeOfDay ? _self.timeOfDay : timeOfDay // ignore: cast_nullable_to_non_nullable
as double,dayCycle: null == dayCycle ? _self.dayCycle : dayCycle // ignore: cast_nullable_to_non_nullable
as bool,dayMinutes: null == dayMinutes ? _self.dayMinutes : dayMinutes // ignore: cast_nullable_to_non_nullable
as double,cloudSpeed: null == cloudSpeed ? _self.cloudSpeed : cloudSpeed // ignore: cast_nullable_to_non_nullable
as double,fogEnabled: null == fogEnabled ? _self.fogEnabled : fogEnabled // ignore: cast_nullable_to_non_nullable
as bool,fogDensity: null == fogDensity ? _self.fogDensity : fogDensity // ignore: cast_nullable_to_non_nullable
as double,fogStart: null == fogStart ? _self.fogStart : fogStart // ignore: cast_nullable_to_non_nullable
as double,fogHeightFalloff: null == fogHeightFalloff ? _self.fogHeightFalloff : fogHeightFalloff // ignore: cast_nullable_to_non_nullable
as double,fogSunScatter: null == fogSunScatter ? _self.fogSunScatter : fogSunScatter // ignore: cast_nullable_to_non_nullable
as double,fogTint: null == fogTint ? _self.fogTint : fogTint // ignore: cast_nullable_to_non_nullable
as FogTint,environmentLight: null == environmentLight ? _self.environmentLight : environmentLight // ignore: cast_nullable_to_non_nullable
as double,sunLight: null == sunLight ? _self.sunLight : sunLight // ignore: cast_nullable_to_non_nullable
as double,bloomIntensity: null == bloomIntensity ? _self.bloomIntensity : bloomIntensity // ignore: cast_nullable_to_non_nullable
as double,contrast: null == contrast ? _self.contrast : contrast // ignore: cast_nullable_to_non_nullable
as double,saturation: null == saturation ? _self.saturation : saturation // ignore: cast_nullable_to_non_nullable
as double,temperature: null == temperature ? _self.temperature : temperature // ignore: cast_nullable_to_non_nullable
as double,effectsVolume: null == effectsVolume ? _self.effectsVolume : effectsVolume // ignore: cast_nullable_to_non_nullable
as double,footstepsVolume: null == footstepsVolume ? _self.footstepsVolume : footstepsVolume // ignore: cast_nullable_to_non_nullable
as double,announcerVolume: null == announcerVolume ? _self.announcerVolume : announcerVolume // ignore: cast_nullable_to_non_nullable
as double,announcerEnabled: null == announcerEnabled ? _self.announcerEnabled : announcerEnabled // ignore: cast_nullable_to_non_nullable
as bool,ambientVolume: null == ambientVolume ? _self.ambientVolume : ambientVolume // ignore: cast_nullable_to_non_nullable
as double,uiVolume: null == uiVolume ? _self.uiVolume : uiVolume // ignore: cast_nullable_to_non_nullable
as double,weaponSway: null == weaponSway ? _self.weaponSway : weaponSway // ignore: cast_nullable_to_non_nullable
as double,crosshairScale: null == crosshairScale ? _self.crosshairScale : crosshairScale // ignore: cast_nullable_to_non_nullable
as double,hitMarkers: null == hitMarkers ? _self.hitMarkers : hitMarkers // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [GameSettings].
extension GameSettingsPatterns on GameSettings {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _GameSettings value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _GameSettings() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _GameSettings value)  $default,){
final _that = this;
switch (_that) {
case _GameSettings():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _GameSettings value)?  $default,){
final _that = this;
switch (_that) {
case _GameSettings() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( double sensitivity,  double volume,  double fieldOfView,  bool invertY,  bool smoothLook,  double adsSensitivityScale,  bool toggleAim,  bool toggleCrouch,  Map<String, int> keyBindings,  GraphicsPreset graphicsPreset,  double renderScale,  EdgeSmoothing smoothing,  bool shadows,  bool ambientOcclusion,  double aoIntensity,  double aoRadius,  bool contactShadows,  bool screenReflections,  bool globalIllumination,  double reflectionIntensity,  bool bloom,  bool adaptiveQuality,  int frameRateLimit,  int lightingVersion,  bool autoExposure,  bool volumetricFog,  double exposure,  SkyPreset skyPreset,  double timeOfDay,  bool dayCycle,  double dayMinutes,  double cloudSpeed,  bool fogEnabled,  double fogDensity,  double fogStart,  double fogHeightFalloff,  double fogSunScatter,  FogTint fogTint,  double environmentLight,  double sunLight,  double bloomIntensity,  double contrast,  double saturation,  double temperature,  double effectsVolume,  double footstepsVolume,  double announcerVolume,  bool announcerEnabled,  double ambientVolume,  double uiVolume,  double weaponSway,  double crosshairScale,  bool hitMarkers)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _GameSettings() when $default != null:
return $default(_that.sensitivity,_that.volume,_that.fieldOfView,_that.invertY,_that.smoothLook,_that.adsSensitivityScale,_that.toggleAim,_that.toggleCrouch,_that.keyBindings,_that.graphicsPreset,_that.renderScale,_that.smoothing,_that.shadows,_that.ambientOcclusion,_that.aoIntensity,_that.aoRadius,_that.contactShadows,_that.screenReflections,_that.globalIllumination,_that.reflectionIntensity,_that.bloom,_that.adaptiveQuality,_that.frameRateLimit,_that.lightingVersion,_that.autoExposure,_that.volumetricFog,_that.exposure,_that.skyPreset,_that.timeOfDay,_that.dayCycle,_that.dayMinutes,_that.cloudSpeed,_that.fogEnabled,_that.fogDensity,_that.fogStart,_that.fogHeightFalloff,_that.fogSunScatter,_that.fogTint,_that.environmentLight,_that.sunLight,_that.bloomIntensity,_that.contrast,_that.saturation,_that.temperature,_that.effectsVolume,_that.footstepsVolume,_that.announcerVolume,_that.announcerEnabled,_that.ambientVolume,_that.uiVolume,_that.weaponSway,_that.crosshairScale,_that.hitMarkers);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( double sensitivity,  double volume,  double fieldOfView,  bool invertY,  bool smoothLook,  double adsSensitivityScale,  bool toggleAim,  bool toggleCrouch,  Map<String, int> keyBindings,  GraphicsPreset graphicsPreset,  double renderScale,  EdgeSmoothing smoothing,  bool shadows,  bool ambientOcclusion,  double aoIntensity,  double aoRadius,  bool contactShadows,  bool screenReflections,  bool globalIllumination,  double reflectionIntensity,  bool bloom,  bool adaptiveQuality,  int frameRateLimit,  int lightingVersion,  bool autoExposure,  bool volumetricFog,  double exposure,  SkyPreset skyPreset,  double timeOfDay,  bool dayCycle,  double dayMinutes,  double cloudSpeed,  bool fogEnabled,  double fogDensity,  double fogStart,  double fogHeightFalloff,  double fogSunScatter,  FogTint fogTint,  double environmentLight,  double sunLight,  double bloomIntensity,  double contrast,  double saturation,  double temperature,  double effectsVolume,  double footstepsVolume,  double announcerVolume,  bool announcerEnabled,  double ambientVolume,  double uiVolume,  double weaponSway,  double crosshairScale,  bool hitMarkers)  $default,) {final _that = this;
switch (_that) {
case _GameSettings():
return $default(_that.sensitivity,_that.volume,_that.fieldOfView,_that.invertY,_that.smoothLook,_that.adsSensitivityScale,_that.toggleAim,_that.toggleCrouch,_that.keyBindings,_that.graphicsPreset,_that.renderScale,_that.smoothing,_that.shadows,_that.ambientOcclusion,_that.aoIntensity,_that.aoRadius,_that.contactShadows,_that.screenReflections,_that.globalIllumination,_that.reflectionIntensity,_that.bloom,_that.adaptiveQuality,_that.frameRateLimit,_that.lightingVersion,_that.autoExposure,_that.volumetricFog,_that.exposure,_that.skyPreset,_that.timeOfDay,_that.dayCycle,_that.dayMinutes,_that.cloudSpeed,_that.fogEnabled,_that.fogDensity,_that.fogStart,_that.fogHeightFalloff,_that.fogSunScatter,_that.fogTint,_that.environmentLight,_that.sunLight,_that.bloomIntensity,_that.contrast,_that.saturation,_that.temperature,_that.effectsVolume,_that.footstepsVolume,_that.announcerVolume,_that.announcerEnabled,_that.ambientVolume,_that.uiVolume,_that.weaponSway,_that.crosshairScale,_that.hitMarkers);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( double sensitivity,  double volume,  double fieldOfView,  bool invertY,  bool smoothLook,  double adsSensitivityScale,  bool toggleAim,  bool toggleCrouch,  Map<String, int> keyBindings,  GraphicsPreset graphicsPreset,  double renderScale,  EdgeSmoothing smoothing,  bool shadows,  bool ambientOcclusion,  double aoIntensity,  double aoRadius,  bool contactShadows,  bool screenReflections,  bool globalIllumination,  double reflectionIntensity,  bool bloom,  bool adaptiveQuality,  int frameRateLimit,  int lightingVersion,  bool autoExposure,  bool volumetricFog,  double exposure,  SkyPreset skyPreset,  double timeOfDay,  bool dayCycle,  double dayMinutes,  double cloudSpeed,  bool fogEnabled,  double fogDensity,  double fogStart,  double fogHeightFalloff,  double fogSunScatter,  FogTint fogTint,  double environmentLight,  double sunLight,  double bloomIntensity,  double contrast,  double saturation,  double temperature,  double effectsVolume,  double footstepsVolume,  double announcerVolume,  bool announcerEnabled,  double ambientVolume,  double uiVolume,  double weaponSway,  double crosshairScale,  bool hitMarkers)?  $default,) {final _that = this;
switch (_that) {
case _GameSettings() when $default != null:
return $default(_that.sensitivity,_that.volume,_that.fieldOfView,_that.invertY,_that.smoothLook,_that.adsSensitivityScale,_that.toggleAim,_that.toggleCrouch,_that.keyBindings,_that.graphicsPreset,_that.renderScale,_that.smoothing,_that.shadows,_that.ambientOcclusion,_that.aoIntensity,_that.aoRadius,_that.contactShadows,_that.screenReflections,_that.globalIllumination,_that.reflectionIntensity,_that.bloom,_that.adaptiveQuality,_that.frameRateLimit,_that.lightingVersion,_that.autoExposure,_that.volumetricFog,_that.exposure,_that.skyPreset,_that.timeOfDay,_that.dayCycle,_that.dayMinutes,_that.cloudSpeed,_that.fogEnabled,_that.fogDensity,_that.fogStart,_that.fogHeightFalloff,_that.fogSunScatter,_that.fogTint,_that.environmentLight,_that.sunLight,_that.bloomIntensity,_that.contrast,_that.saturation,_that.temperature,_that.effectsVolume,_that.footstepsVolume,_that.announcerVolume,_that.announcerEnabled,_that.ambientVolume,_that.uiVolume,_that.weaponSway,_that.crosshairScale,_that.hitMarkers);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _GameSettings implements GameSettings {
  const _GameSettings({this.sensitivity = 0.0016, this.volume = 0.45, this.fieldOfView = 75, this.invertY = false, this.smoothLook = false, this.adsSensitivityScale = 1.0, this.toggleAim = false, this.toggleCrouch = false,  Map<String, int> keyBindings = const <String, int>{}, this.graphicsPreset = GraphicsPreset.balanced, this.renderScale = 0.9, this.smoothing = EdgeSmoothing.fxaa, this.shadows = true, this.ambientOcclusion = true, this.aoIntensity = 0.65, this.aoRadius = 0.33, this.contactShadows = false, this.screenReflections = false, this.globalIllumination = false, this.reflectionIntensity = 0.65, this.bloom = true, this.adaptiveQuality = true, this.frameRateLimit = 60, this.lightingVersion = 1, this.autoExposure = true, this.volumetricFog = true, this.exposure = 1.0, this.skyPreset = SkyPreset.clear, this.timeOfDay = 12.0, this.dayCycle = true, this.dayMinutes = 20.0, this.cloudSpeed = 1.0, this.fogEnabled = true, this.fogDensity = 0.012, this.fogStart = 12.0, this.fogHeightFalloff = 0.12, this.fogSunScatter = 0.3, this.fogTint = FogTint.sky, this.environmentLight = 0.7, this.sunLight = 2.0, this.bloomIntensity = 0.08, this.contrast = 1.04, this.saturation = 0.93, this.temperature = -0.03, this.effectsVolume = 0.7, this.footstepsVolume = 0.45, this.announcerVolume = 1.0, this.announcerEnabled = true, this.ambientVolume = 0.55, this.uiVolume = 0.7, this.weaponSway = 0.65, this.crosshairScale = 1.0, this.hitMarkers = true}): _keyBindings = keyBindings;
  factory _GameSettings.fromJson(Map<String, dynamic> json) => _$GameSettingsFromJson(json);

@override@JsonKey() final  double sensitivity;
@override@JsonKey() final  double volume;
@override@JsonKey() final  double fieldOfView;
@override@JsonKey() final  bool invertY;
@override@JsonKey() final  bool smoothLook;
@override@JsonKey() final  double adsSensitivityScale;
@override@JsonKey() final  bool toggleAim;
@override@JsonKey() final  bool toggleCrouch;
 final  Map<String, int> _keyBindings;
@override@JsonKey() Map<String, int> get keyBindings {
  if (_keyBindings is EqualUnmodifiableMapView) return _keyBindings;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_keyBindings);
}

@override@JsonKey() final  GraphicsPreset graphicsPreset;
@override@JsonKey() final  double renderScale;
@override@JsonKey() final  EdgeSmoothing smoothing;
@override@JsonKey() final  bool shadows;
@override@JsonKey() final  bool ambientOcclusion;
@override@JsonKey() final  double aoIntensity;
@override@JsonKey() final  double aoRadius;
@override@JsonKey() final  bool contactShadows;
@override@JsonKey() final  bool screenReflections;
@override@JsonKey() final  bool globalIllumination;
@override@JsonKey() final  double reflectionIntensity;
@override@JsonKey() final  bool bloom;
@override@JsonKey() final  bool adaptiveQuality;
@override@JsonKey() final  int frameRateLimit;
@override@JsonKey() final  int lightingVersion;
@override@JsonKey() final  bool autoExposure;
@override@JsonKey() final  bool volumetricFog;
@override@JsonKey() final  double exposure;
@override@JsonKey() final  SkyPreset skyPreset;
@override@JsonKey() final  double timeOfDay;
@override@JsonKey() final  bool dayCycle;
@override@JsonKey() final  double dayMinutes;
@override@JsonKey() final  double cloudSpeed;
@override@JsonKey() final  bool fogEnabled;
@override@JsonKey() final  double fogDensity;
@override@JsonKey() final  double fogStart;
@override@JsonKey() final  double fogHeightFalloff;
@override@JsonKey() final  double fogSunScatter;
@override@JsonKey() final  FogTint fogTint;
@override@JsonKey() final  double environmentLight;
@override@JsonKey() final  double sunLight;
@override@JsonKey() final  double bloomIntensity;
@override@JsonKey() final  double contrast;
@override@JsonKey() final  double saturation;
@override@JsonKey() final  double temperature;
@override@JsonKey() final  double effectsVolume;
@override@JsonKey() final  double footstepsVolume;
@override@JsonKey() final  double announcerVolume;
@override@JsonKey() final  bool announcerEnabled;
@override@JsonKey() final  double ambientVolume;
@override@JsonKey() final  double uiVolume;
@override@JsonKey() final  double weaponSway;
@override@JsonKey() final  double crosshairScale;
@override@JsonKey() final  bool hitMarkers;

/// Create a copy of GameSettings
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GameSettingsCopyWith<_GameSettings> get copyWith => __$GameSettingsCopyWithImpl<_GameSettings>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$GameSettingsToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GameSettings&&(identical(other.sensitivity, sensitivity) || other.sensitivity == sensitivity)&&(identical(other.volume, volume) || other.volume == volume)&&(identical(other.fieldOfView, fieldOfView) || other.fieldOfView == fieldOfView)&&(identical(other.invertY, invertY) || other.invertY == invertY)&&(identical(other.smoothLook, smoothLook) || other.smoothLook == smoothLook)&&(identical(other.adsSensitivityScale, adsSensitivityScale) || other.adsSensitivityScale == adsSensitivityScale)&&(identical(other.toggleAim, toggleAim) || other.toggleAim == toggleAim)&&(identical(other.toggleCrouch, toggleCrouch) || other.toggleCrouch == toggleCrouch)&&const DeepCollectionEquality().equals(other.keyBindings, _keyBindings)&&(identical(other.graphicsPreset, graphicsPreset) || other.graphicsPreset == graphicsPreset)&&(identical(other.renderScale, renderScale) || other.renderScale == renderScale)&&(identical(other.smoothing, smoothing) || other.smoothing == smoothing)&&(identical(other.shadows, shadows) || other.shadows == shadows)&&(identical(other.ambientOcclusion, ambientOcclusion) || other.ambientOcclusion == ambientOcclusion)&&(identical(other.aoIntensity, aoIntensity) || other.aoIntensity == aoIntensity)&&(identical(other.aoRadius, aoRadius) || other.aoRadius == aoRadius)&&(identical(other.contactShadows, contactShadows) || other.contactShadows == contactShadows)&&(identical(other.screenReflections, screenReflections) || other.screenReflections == screenReflections)&&(identical(other.globalIllumination, globalIllumination) || other.globalIllumination == globalIllumination)&&(identical(other.reflectionIntensity, reflectionIntensity) || other.reflectionIntensity == reflectionIntensity)&&(identical(other.bloom, bloom) || other.bloom == bloom)&&(identical(other.adaptiveQuality, adaptiveQuality) || other.adaptiveQuality == adaptiveQuality)&&(identical(other.frameRateLimit, frameRateLimit) || other.frameRateLimit == frameRateLimit)&&(identical(other.lightingVersion, lightingVersion) || other.lightingVersion == lightingVersion)&&(identical(other.autoExposure, autoExposure) || other.autoExposure == autoExposure)&&(identical(other.volumetricFog, volumetricFog) || other.volumetricFog == volumetricFog)&&(identical(other.exposure, exposure) || other.exposure == exposure)&&(identical(other.skyPreset, skyPreset) || other.skyPreset == skyPreset)&&(identical(other.timeOfDay, timeOfDay) || other.timeOfDay == timeOfDay)&&(identical(other.dayCycle, dayCycle) || other.dayCycle == dayCycle)&&(identical(other.dayMinutes, dayMinutes) || other.dayMinutes == dayMinutes)&&(identical(other.cloudSpeed, cloudSpeed) || other.cloudSpeed == cloudSpeed)&&(identical(other.fogEnabled, fogEnabled) || other.fogEnabled == fogEnabled)&&(identical(other.fogDensity, fogDensity) || other.fogDensity == fogDensity)&&(identical(other.fogStart, fogStart) || other.fogStart == fogStart)&&(identical(other.fogHeightFalloff, fogHeightFalloff) || other.fogHeightFalloff == fogHeightFalloff)&&(identical(other.fogSunScatter, fogSunScatter) || other.fogSunScatter == fogSunScatter)&&(identical(other.fogTint, fogTint) || other.fogTint == fogTint)&&(identical(other.environmentLight, environmentLight) || other.environmentLight == environmentLight)&&(identical(other.sunLight, sunLight) || other.sunLight == sunLight)&&(identical(other.bloomIntensity, bloomIntensity) || other.bloomIntensity == bloomIntensity)&&(identical(other.contrast, contrast) || other.contrast == contrast)&&(identical(other.saturation, saturation) || other.saturation == saturation)&&(identical(other.temperature, temperature) || other.temperature == temperature)&&(identical(other.effectsVolume, effectsVolume) || other.effectsVolume == effectsVolume)&&(identical(other.footstepsVolume, footstepsVolume) || other.footstepsVolume == footstepsVolume)&&(identical(other.announcerVolume, announcerVolume) || other.announcerVolume == announcerVolume)&&(identical(other.announcerEnabled, announcerEnabled) || other.announcerEnabled == announcerEnabled)&&(identical(other.ambientVolume, ambientVolume) || other.ambientVolume == ambientVolume)&&(identical(other.uiVolume, uiVolume) || other.uiVolume == uiVolume)&&(identical(other.weaponSway, weaponSway) || other.weaponSway == weaponSway)&&(identical(other.crosshairScale, crosshairScale) || other.crosshairScale == crosshairScale)&&(identical(other.hitMarkers, hitMarkers) || other.hitMarkers == hitMarkers));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hashAll([runtimeType,sensitivity,volume,fieldOfView,invertY,smoothLook,adsSensitivityScale,toggleAim,toggleCrouch,const DeepCollectionEquality().hash(_keyBindings),graphicsPreset,renderScale,smoothing,shadows,ambientOcclusion,aoIntensity,aoRadius,contactShadows,screenReflections,globalIllumination,reflectionIntensity,bloom,adaptiveQuality,frameRateLimit,lightingVersion,autoExposure,volumetricFog,exposure,skyPreset,timeOfDay,dayCycle,dayMinutes,cloudSpeed,fogEnabled,fogDensity,fogStart,fogHeightFalloff,fogSunScatter,fogTint,environmentLight,sunLight,bloomIntensity,contrast,saturation,temperature,effectsVolume,footstepsVolume,announcerVolume,announcerEnabled,ambientVolume,uiVolume,weaponSway,crosshairScale,hitMarkers]);
}

@override
String toString() {
    return 'GameSettings(sensitivity: $sensitivity, volume: $volume, fieldOfView: $fieldOfView, invertY: $invertY, smoothLook: $smoothLook, adsSensitivityScale: $adsSensitivityScale, toggleAim: $toggleAim, toggleCrouch: $toggleCrouch, keyBindings: $keyBindings, graphicsPreset: $graphicsPreset, renderScale: $renderScale, smoothing: $smoothing, shadows: $shadows, ambientOcclusion: $ambientOcclusion, aoIntensity: $aoIntensity, aoRadius: $aoRadius, contactShadows: $contactShadows, screenReflections: $screenReflections, globalIllumination: $globalIllumination, reflectionIntensity: $reflectionIntensity, bloom: $bloom, adaptiveQuality: $adaptiveQuality, frameRateLimit: $frameRateLimit, lightingVersion: $lightingVersion, autoExposure: $autoExposure, volumetricFog: $volumetricFog, exposure: $exposure, skyPreset: $skyPreset, timeOfDay: $timeOfDay, dayCycle: $dayCycle, dayMinutes: $dayMinutes, cloudSpeed: $cloudSpeed, fogEnabled: $fogEnabled, fogDensity: $fogDensity, fogStart: $fogStart, fogHeightFalloff: $fogHeightFalloff, fogSunScatter: $fogSunScatter, fogTint: $fogTint, environmentLight: $environmentLight, sunLight: $sunLight, bloomIntensity: $bloomIntensity, contrast: $contrast, saturation: $saturation, temperature: $temperature, effectsVolume: $effectsVolume, footstepsVolume: $footstepsVolume, announcerVolume: $announcerVolume, announcerEnabled: $announcerEnabled, ambientVolume: $ambientVolume, uiVolume: $uiVolume, weaponSway: $weaponSway, crosshairScale: $crosshairScale, hitMarkers: $hitMarkers)';
}


}

/// @nodoc
abstract mixin class _$GameSettingsCopyWith<$Res> implements $GameSettingsCopyWith<$Res> {
  factory _$GameSettingsCopyWith(_GameSettings value, $Res Function(_GameSettings) _then) = __$GameSettingsCopyWithImpl;
@override @useResult
$Res call({
 double sensitivity, double volume, double fieldOfView, bool invertY, bool smoothLook, double adsSensitivityScale, bool toggleAim, bool toggleCrouch, Map<String, int> keyBindings, GraphicsPreset graphicsPreset, double renderScale, EdgeSmoothing smoothing, bool shadows, bool ambientOcclusion, double aoIntensity, double aoRadius, bool contactShadows, bool screenReflections, bool globalIllumination, double reflectionIntensity, bool bloom, bool adaptiveQuality, int frameRateLimit, int lightingVersion, bool autoExposure, bool volumetricFog, double exposure, SkyPreset skyPreset, double timeOfDay, bool dayCycle, double dayMinutes, double cloudSpeed, bool fogEnabled, double fogDensity, double fogStart, double fogHeightFalloff, double fogSunScatter, FogTint fogTint, double environmentLight, double sunLight, double bloomIntensity, double contrast, double saturation, double temperature, double effectsVolume, double footstepsVolume, double announcerVolume, bool announcerEnabled, double ambientVolume, double uiVolume, double weaponSway, double crosshairScale, bool hitMarkers
});




}
/// @nodoc
class __$GameSettingsCopyWithImpl<$Res>
    implements _$GameSettingsCopyWith<$Res> {
  __$GameSettingsCopyWithImpl(this._self, this._then);

  final _GameSettings _self;
  final $Res Function(_GameSettings) _then;

/// Create a copy of GameSettings
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? sensitivity = null,Object? volume = null,Object? fieldOfView = null,Object? invertY = null,Object? smoothLook = null,Object? adsSensitivityScale = null,Object? toggleAim = null,Object? toggleCrouch = null,Object? keyBindings = null,Object? graphicsPreset = null,Object? renderScale = null,Object? smoothing = null,Object? shadows = null,Object? ambientOcclusion = null,Object? aoIntensity = null,Object? aoRadius = null,Object? contactShadows = null,Object? screenReflections = null,Object? globalIllumination = null,Object? reflectionIntensity = null,Object? bloom = null,Object? adaptiveQuality = null,Object? frameRateLimit = null,Object? lightingVersion = null,Object? autoExposure = null,Object? volumetricFog = null,Object? exposure = null,Object? skyPreset = null,Object? timeOfDay = null,Object? dayCycle = null,Object? dayMinutes = null,Object? cloudSpeed = null,Object? fogEnabled = null,Object? fogDensity = null,Object? fogStart = null,Object? fogHeightFalloff = null,Object? fogSunScatter = null,Object? fogTint = null,Object? environmentLight = null,Object? sunLight = null,Object? bloomIntensity = null,Object? contrast = null,Object? saturation = null,Object? temperature = null,Object? effectsVolume = null,Object? footstepsVolume = null,Object? announcerVolume = null,Object? announcerEnabled = null,Object? ambientVolume = null,Object? uiVolume = null,Object? weaponSway = null,Object? crosshairScale = null,Object? hitMarkers = null,}) {
  return _then(_GameSettings(
sensitivity: null == sensitivity ? _self.sensitivity : sensitivity // ignore: cast_nullable_to_non_nullable
as double,volume: null == volume ? _self.volume : volume // ignore: cast_nullable_to_non_nullable
as double,fieldOfView: null == fieldOfView ? _self.fieldOfView : fieldOfView // ignore: cast_nullable_to_non_nullable
as double,invertY: null == invertY ? _self.invertY : invertY // ignore: cast_nullable_to_non_nullable
as bool,smoothLook: null == smoothLook ? _self.smoothLook : smoothLook // ignore: cast_nullable_to_non_nullable
as bool,adsSensitivityScale: null == adsSensitivityScale ? _self.adsSensitivityScale : adsSensitivityScale // ignore: cast_nullable_to_non_nullable
as double,toggleAim: null == toggleAim ? _self.toggleAim : toggleAim // ignore: cast_nullable_to_non_nullable
as bool,toggleCrouch: null == toggleCrouch ? _self.toggleCrouch : toggleCrouch // ignore: cast_nullable_to_non_nullable
as bool,keyBindings: null == keyBindings ? _self._keyBindings : keyBindings // ignore: cast_nullable_to_non_nullable
as Map<String, int>,graphicsPreset: null == graphicsPreset ? _self.graphicsPreset : graphicsPreset // ignore: cast_nullable_to_non_nullable
as GraphicsPreset,renderScale: null == renderScale ? _self.renderScale : renderScale // ignore: cast_nullable_to_non_nullable
as double,smoothing: null == smoothing ? _self.smoothing : smoothing // ignore: cast_nullable_to_non_nullable
as EdgeSmoothing,shadows: null == shadows ? _self.shadows : shadows // ignore: cast_nullable_to_non_nullable
as bool,ambientOcclusion: null == ambientOcclusion ? _self.ambientOcclusion : ambientOcclusion // ignore: cast_nullable_to_non_nullable
as bool,aoIntensity: null == aoIntensity ? _self.aoIntensity : aoIntensity // ignore: cast_nullable_to_non_nullable
as double,aoRadius: null == aoRadius ? _self.aoRadius : aoRadius // ignore: cast_nullable_to_non_nullable
as double,contactShadows: null == contactShadows ? _self.contactShadows : contactShadows // ignore: cast_nullable_to_non_nullable
as bool,screenReflections: null == screenReflections ? _self.screenReflections : screenReflections // ignore: cast_nullable_to_non_nullable
as bool,globalIllumination: null == globalIllumination ? _self.globalIllumination : globalIllumination // ignore: cast_nullable_to_non_nullable
as bool,reflectionIntensity: null == reflectionIntensity ? _self.reflectionIntensity : reflectionIntensity // ignore: cast_nullable_to_non_nullable
as double,bloom: null == bloom ? _self.bloom : bloom // ignore: cast_nullable_to_non_nullable
as bool,adaptiveQuality: null == adaptiveQuality ? _self.adaptiveQuality : adaptiveQuality // ignore: cast_nullable_to_non_nullable
as bool,frameRateLimit: null == frameRateLimit ? _self.frameRateLimit : frameRateLimit // ignore: cast_nullable_to_non_nullable
as int,lightingVersion: null == lightingVersion ? _self.lightingVersion : lightingVersion // ignore: cast_nullable_to_non_nullable
as int,autoExposure: null == autoExposure ? _self.autoExposure : autoExposure // ignore: cast_nullable_to_non_nullable
as bool,volumetricFog: null == volumetricFog ? _self.volumetricFog : volumetricFog // ignore: cast_nullable_to_non_nullable
as bool,exposure: null == exposure ? _self.exposure : exposure // ignore: cast_nullable_to_non_nullable
as double,skyPreset: null == skyPreset ? _self.skyPreset : skyPreset // ignore: cast_nullable_to_non_nullable
as SkyPreset,timeOfDay: null == timeOfDay ? _self.timeOfDay : timeOfDay // ignore: cast_nullable_to_non_nullable
as double,dayCycle: null == dayCycle ? _self.dayCycle : dayCycle // ignore: cast_nullable_to_non_nullable
as bool,dayMinutes: null == dayMinutes ? _self.dayMinutes : dayMinutes // ignore: cast_nullable_to_non_nullable
as double,cloudSpeed: null == cloudSpeed ? _self.cloudSpeed : cloudSpeed // ignore: cast_nullable_to_non_nullable
as double,fogEnabled: null == fogEnabled ? _self.fogEnabled : fogEnabled // ignore: cast_nullable_to_non_nullable
as bool,fogDensity: null == fogDensity ? _self.fogDensity : fogDensity // ignore: cast_nullable_to_non_nullable
as double,fogStart: null == fogStart ? _self.fogStart : fogStart // ignore: cast_nullable_to_non_nullable
as double,fogHeightFalloff: null == fogHeightFalloff ? _self.fogHeightFalloff : fogHeightFalloff // ignore: cast_nullable_to_non_nullable
as double,fogSunScatter: null == fogSunScatter ? _self.fogSunScatter : fogSunScatter // ignore: cast_nullable_to_non_nullable
as double,fogTint: null == fogTint ? _self.fogTint : fogTint // ignore: cast_nullable_to_non_nullable
as FogTint,environmentLight: null == environmentLight ? _self.environmentLight : environmentLight // ignore: cast_nullable_to_non_nullable
as double,sunLight: null == sunLight ? _self.sunLight : sunLight // ignore: cast_nullable_to_non_nullable
as double,bloomIntensity: null == bloomIntensity ? _self.bloomIntensity : bloomIntensity // ignore: cast_nullable_to_non_nullable
as double,contrast: null == contrast ? _self.contrast : contrast // ignore: cast_nullable_to_non_nullable
as double,saturation: null == saturation ? _self.saturation : saturation // ignore: cast_nullable_to_non_nullable
as double,temperature: null == temperature ? _self.temperature : temperature // ignore: cast_nullable_to_non_nullable
as double,effectsVolume: null == effectsVolume ? _self.effectsVolume : effectsVolume // ignore: cast_nullable_to_non_nullable
as double,footstepsVolume: null == footstepsVolume ? _self.footstepsVolume : footstepsVolume // ignore: cast_nullable_to_non_nullable
as double,announcerVolume: null == announcerVolume ? _self.announcerVolume : announcerVolume // ignore: cast_nullable_to_non_nullable
as double,announcerEnabled: null == announcerEnabled ? _self.announcerEnabled : announcerEnabled // ignore: cast_nullable_to_non_nullable
as bool,ambientVolume: null == ambientVolume ? _self.ambientVolume : ambientVolume // ignore: cast_nullable_to_non_nullable
as double,uiVolume: null == uiVolume ? _self.uiVolume : uiVolume // ignore: cast_nullable_to_non_nullable
as double,weaponSway: null == weaponSway ? _self.weaponSway : weaponSway // ignore: cast_nullable_to_non_nullable
as double,crosshairScale: null == crosshairScale ? _self.crosshairScale : crosshairScale // ignore: cast_nullable_to_non_nullable
as double,hitMarkers: null == hitMarkers ? _self.hitMarkers : hitMarkers // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
