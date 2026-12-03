import 'package:flutter/foundation.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

enum SoundCue {
  grenadeThrow,
  grenadeBounce,
  flashbang,
  smoke,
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
}

class GameAudio {
  GameAudio() {
    _active = this;
  }
  static GameAudio? _active;
  static void interface(SoundCue cue) => _active?.play(cue);
  final _engine = SoLoud.instance;
  final _sources = <SoundCue, AudioSource>{};
  bool _ready = false, _disposed = false;
  double volume = 0.45;
  double effectsVolume = 0.7, footstepsVolume = 0.45;
  Future<void>? _initialization;
  bool get ready => _ready;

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
      SoundCue.grenadeThrow: 'grenade_throw',
      SoundCue.grenadeBounce: 'grenade_bounce',
      SoundCue.flashbang: 'flashbang',
      SoundCue.smoke: 'smoke',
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

  void play(SoundCue cue) {
    final source = _sources[cue];
    if (!_ready || _disposed || source == null || volume == 0) return;
    _engine.play(
      source,
      volume:
          volume *
          ((cue == SoundCue.step || cue == SoundCue.step2)
              ? footstepsVolume
              : effectsVolume),
    );
  }

  void stop() {
    if (_ready && !_disposed) _engine.stopAll();
  }

  void dispose() {
    _disposed = true;
    if (identical(_active, this)) _active = null;
    _ready = false;
    if (_engine.isInitialized) _engine.deinit();
  }
}
