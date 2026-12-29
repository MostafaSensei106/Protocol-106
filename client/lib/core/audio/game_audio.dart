import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

import '../levels/level_manifest.dart';
import '../settings/game_settings.dart';
import 'ambient_playback.dart';
import 'coastal_ambience.dart';
import '../rendering/surf_timing.dart';

import 'package:vector_math/vector_math.dart' as vm;

enum SoundCue {
  glassBreak,
  glassTinkle,
  weaponDrop,
  grenadeThrow,
  fireInTheHole,
  grenadeBounce,
  smokeBounce,
  flashbang,
  flashbang2,
  smoke,
  shellDrop1,
  shellDrop2,
  shellDrop3,
  shotgunShellDrop1,
  shotgunShellDrop2,
  shotgunShellDrop3,
  rifle,
  pistol,
  shotgun,
  sniper,
  carbine,
  smg,
  reload,
  hit,
  kill,
  step,
  step2,
  uiClick,
  uiRelease,
  uiHover,
  equip,
  empty,
  zoom,
  ak47Out,
  ak47In,
  ak47Bolt,
  m4Out,
  m4In,
  m4Bolt,
  pistolOut,
  pistolIn,
  pistolBolt,
  p90Out,
  p90In,
  p90Bolt,
  scoutOut,
  scoutIn,
  scoutBolt,
  shotgunShell,
  shotgunPump,
  firstBlood,
  doubleKill,
  tripleKill,
  multiKill,
  dominating,
  unstoppable,
  annihilation,
  eradication,
  headshot,
  killshot,
  precisionKill,
  tangoDown,
  enemyEliminated,
  terroristsWin,
  counterTerroristsWin,
}

class GameAudio {
  GameAudio() {
    _active = this;
  }
  static GameAudio? _active;
  static bool get hasActive => _active != null;
  static void interface(SoundCue cue) => _active?.play(cue);
  final _engine = SoLoud.instance;
  final _sources = <SoundCue, AudioSource>{};
  final _ambientSources = <String, AudioSource>{};
  final _coastalVoices = <String, SoundHandle>{};
  double _previousSurfPhase = 0;

  Future<void> prepareCoastalAudio() async {
    await initialize();
    for (final asset in [
      CoastalAmbience.windAsset,
      CoastalAmbience.surfAsset,
    ]) {
      if (_disposed) return;
      if (_ambientSources.containsKey(asset)) continue;
      final source = await _engine.loadAsset(asset);
      if (_disposed) {
        if (_engine.isInitialized) await _engine.disposeSource(source);
        return;
      }
      _ambientSources[asset] = source;
    }
  }

  void syncCoastalAudio(
    vm.Vector3 position,
    double yaw,
    double time, {
    double? enclosure,
  }) {
    if (!_ready || _disposed) return;
    final mix = CoastalAmbience.mix(position, yaw, time, enclosure: enclosure);
    final gain = volume * ambientVolume * (_announcerPlaying ? .45 : 1);
    final phase = SurfTiming.phase(position.z, time);
    final surfSource = _ambientSources[CoastalAmbience.surfAsset];
    if (phase >= .36 &&
        _previousSurfPhase < .36 &&
        surfSource != null &&
        gain > 0) {
      _engine.play(
        surfSource,
        volume: (gain * mix.surf * .45).clamp(0.0, 1.0),
        pan: mix.pan,
      );
    }
    _previousSurfPhase = phase;
    for (final (asset, scale) in [
      (CoastalAmbience.windAsset, mix.wind),
      (CoastalAmbience.surfAsset, mix.surf),
    ]) {
      final source = _ambientSources[asset];
      if (source == null) continue;
      final level = (gain * scale).clamp(0.0, 1.0);
      if (level <= 0) {
        final handle = _coastalVoices.remove(asset);
        if (handle != null) unawaited(_engine.stop(handle));
        continue;
      }
      final handle = _coastalVoices.putIfAbsent(
        asset,
        () => _engine.play(source, volume: level, looping: true),
      );
      _engine.setVolume(handle, level);
      _engine.setPan(handle, asset == CoastalAmbience.surfAsset ? mix.pan : 0);
    }
  }

  late final _ambient = AmbientPlayback<SoundHandle>(
    play: (asset, gain) =>
        _engine.play(_ambientSources[asset]!, volume: gain, looping: true),
    stop: (handle) {
      if (!_engine.isInitialized) return;
      _engine.setPause(handle, true);
      unawaited(
        _engine.stop(handle).catchError((Object error) {
          debugPrint('Ambient voice could not stop: $error');
        }),
      );
    },
    setVolume: (handle, gain) => _engine.setVolume(handle, gain),
  );

  Future<void> prepareLevelAudio(List<LevelAudioZone> zones) async {
    await initialize();
    for (final zone in zones) {
      if (_disposed) return;
      if (_ambientSources.containsKey(zone.asset)) continue;
      final source = await _engine.loadAsset(zone.asset);
      if (_disposed) {
        if (_engine.isInitialized) await _engine.disposeSource(source);
        return;
      }
      _ambientSources[zone.asset] = source;
    }
  }

  void syncAmbient(LevelAudioZone? zone) {
    if (!_ready || _disposed) return;
    final duck = _announcerPlaying ? 0.45 : 1.0;
    _ambient.sync(
      zone != null && _ambientSources.containsKey(zone.asset) ? zone : null,
      gain: volume * ambientVolume * duck,
    );
  }

  bool _ready = false, _disposed = false;
  double volume = 0.45;
  double effectsVolume = 0.7, footstepsVolume = 0.45;
  double announcerVolume = 1.0, ambientVolume = 0.55, uiVolume = 0.7;
  bool announcerEnabled = true;
  Future<void>? _initialization;
  bool get ready => _ready;

  void applySettings(GameSettings settings) {
    volume = settings.volume;
    effectsVolume = settings.effectsVolume;
    footstepsVolume = settings.footstepsVolume;
    announcerVolume = settings.announcerVolume;
    announcerEnabled = settings.announcerEnabled;
    ambientVolume = settings.ambientVolume;
    uiVolume = settings.uiVolume;
  }

  Future<void> initialize() {
    if (_ready) return Future.value();
    return _initialization ??= _load().catchError((
      Object error,
      StackTrace stack,
    ) {
      _initialization = null;
      debugPrint('Audio initialization failed: $error');
      Error.throwWithStackTrace(error, stack);
    });
  }

  Future<void> _load() async {
    if (!_engine.isInitialized) await _engine.init();
    if (_disposed) {
      _engine.deinit();
      return;
    }
    const names = {
      SoundCue.glassBreak: 'glass_break',
      SoundCue.glassTinkle: 'glass_tinkle',
      SoundCue.weaponDrop: 'grenade_bounce',
      SoundCue.grenadeThrow: 'grenade_throw',
      SoundCue.fireInTheHole: 'fire_in_the_hole',
      SoundCue.grenadeBounce: 'grenade_bounce',
      SoundCue.smokeBounce: 'smoke_bounce',
      SoundCue.flashbang: 'flashbang',
      SoundCue.flashbang2: 'flashbang2',
      SoundCue.smoke: 'smoke',
      SoundCue.shellDrop1: 'shell_drop1',
      SoundCue.shellDrop2: 'shell_drop2',
      SoundCue.shellDrop3: 'shell_drop3',
      SoundCue.shotgunShellDrop1: 'shotgun_shell_drop1',
      SoundCue.shotgunShellDrop2: 'shotgun_shell_drop2',
      SoundCue.shotgunShellDrop3: 'shotgun_shell_drop3',
      SoundCue.rifle: 'm4_fire',
      SoundCue.pistol: 'pistol_fire',
      SoundCue.shotgun: 'shotgun_fire',
      SoundCue.sniper: 'scout_fire',
      SoundCue.carbine: 'ak47_fire',
      SoundCue.smg: 'mp5_fire',
      SoundCue.reload: 'ak47_out',
      SoundCue.hit: 'hit',
      SoundCue.kill: 'kill',
      SoundCue.step: 'step',
      SoundCue.step2: 'step2',
      SoundCue.uiClick: 'ui_click',
      SoundCue.uiRelease: 'ui_release',
      SoundCue.uiHover: 'ui_hover',
      SoundCue.equip: 'equip',
      SoundCue.empty: 'empty',
      SoundCue.zoom: 'zoom',
      SoundCue.ak47Out: 'ak47_out',
      SoundCue.ak47In: 'ak47_in',
      SoundCue.ak47Bolt: 'ak47_bolt',
      SoundCue.m4Out: 'm4_out',
      SoundCue.m4In: 'm4_in',
      SoundCue.m4Bolt: 'm4_bolt',
      SoundCue.pistolOut: 'pistol_out',
      SoundCue.pistolIn: 'pistol_in',
      SoundCue.pistolBolt: 'pistol_bolt',
      SoundCue.p90Out: 'mp5_out',
      SoundCue.p90In: 'mp5_in',
      SoundCue.p90Bolt: 'mp5_bolt',
      SoundCue.scoutOut: 'scout_out',
      SoundCue.scoutIn: 'scout_in',
      SoundCue.scoutBolt: 'scout_bolt',
      SoundCue.shotgunShell: 'shotgun_shell',
      SoundCue.shotgunPump: 'shotgun_pump',
      SoundCue.firstBlood: 'announcer_first_blood',
      SoundCue.doubleKill: 'announcer_double_kill',
      SoundCue.tripleKill: 'announcer_triple_kill',
      SoundCue.multiKill: 'announcer_multi_kill',
      SoundCue.dominating: 'announcer_dominating',
      SoundCue.unstoppable: 'announcer_unstoppable',
      SoundCue.annihilation: 'announcer_annihilation',
      SoundCue.eradication: 'announcer_eradication',
      SoundCue.headshot: 'announcer_headshot',
      SoundCue.killshot: 'announcer_killshot',
      SoundCue.precisionKill: 'announcer_precision_kill',
      SoundCue.tangoDown: 'announcer_tango_down',
      SoundCue.enemyEliminated: 'announcer_enemy_eliminated',
      SoundCue.terroristsWin: 'terrorists_win',
      SoundCue.counterTerroristsWin: 'counter_terrorists_win',
    };
    for (final entry in names.entries) {
      final source = await _engine.loadAsset(
        'assets/resources/audio/source/${entry.value}.wav',
      );
      if (_disposed) {
        _engine.deinit();
        return;
      }
      _sources[entry.key] = source;
    }
    _ready = true;
    debugPrint('Game audio ready: ${_sources.length} samples loaded.');
  }

  SoundHandle? _announcerHandle;
  bool get _announcerPlaying {
    final handle = _announcerHandle;
    return handle != null &&
        _engine.isInitialized &&
        _engine.getIsValidVoiceHandle(handle);
  }

  void playSpatial(
    SoundCue cue,
    vm.Vector3 position,
    vm.Vector3 listener,
    double yaw,
  ) {
    final source = _sources[cue];
    if (!_ready || _disposed || source == null) return;
    final delta = position - listener;
    final distance = delta.length;
    final right = vm.Vector3(math.cos(yaw), 0, -math.sin(yaw));
    final pan = distance > .001
        ? (delta.dot(right) / distance).clamp(-.9, .9)
        : 0.0;
    final scale = cue == SoundCue.glassTinkle
        ? .28
        : cue == SoundCue.weaponDrop
        ? .65
        : 1.0;
    final gain =
        (volume * effectsVolume * scale / (1 + distance * distance / 225))
            .clamp(0.0, 1.0);
    if (gain > .001) _engine.play(source, volume: gain, pan: pan);
  }

  void play(SoundCue cue) {
    final source = _sources[cue];
    if (!_ready || _disposed || source == null || volume <= 0) return;
    if (cue.index >= SoundCue.firstBlood.index) {
      if (!announcerEnabled || announcerVolume <= 0) return;
      final previous = _announcerHandle;
      if (previous != null && _engine.getIsValidVoiceHandle(previous)) {
        _engine.setPause(previous, true);
        unawaited(_engine.stop(previous));
      }
      // Announcer recordings sit ~14 dB below gunfire RMS, so boost gain here.
      final voiceGain = (volume * announcerVolume * 2.1).clamp(0.0, 1.0);
      _announcerHandle = _engine.play(source, volume: voiceGain);
      return;
    }
    final isUi =
        cue == SoundCue.uiClick ||
        cue == SoundCue.uiRelease ||
        cue == SoundCue.uiHover;
    if (isUi) {
      final gain = (volume * uiVolume).clamp(0.0, 1.0);
      if (gain > 0) _engine.play(source, volume: gain);
      return;
    }
    final isStep = cue == SoundCue.step || cue == SoundCue.step2;
    final isShell =
        cue == SoundCue.shellDrop1 ||
        cue == SoundCue.shellDrop2 ||
        cue == SoundCue.shellDrop3 ||
        cue == SoundCue.shotgunShellDrop1 ||
        cue == SoundCue.shotgunShellDrop2 ||
        cue == SoundCue.shotgunShellDrop3;
    final cueScale = isShell
        ? 0.45
        : cue == SoundCue.fireInTheHole
        ? 0.9
        : 1.0;
    final duckScale = (!isStep && cue != SoundCue.kill && _announcerPlaying)
        ? 0.55
        : 1.0;
    final gain =
        (volume *
                (isStep ? footstepsVolume : effectsVolume) *
                cueScale *
                duckScale)
            .clamp(0.0, 1.0);
    if (gain <= 0) return;
    _engine.play(source, volume: gain, pan: isShell ? 0.22 : 0.0);
  }

  void stop() {
    _announcerHandle = null;
    _ambient.stop();
    _coastalVoices.clear();
    if (_ready && !_disposed) _engine.stopAll();
  }

  void dispose() {
    _ambient.stop();
    _coastalVoices.clear();
    _disposed = true;
    if (identical(_active, this)) _active = null;
    _ready = false;
    if (_engine.isInitialized) _engine.deinit();
  }
}
