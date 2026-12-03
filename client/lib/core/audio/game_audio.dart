import 'package:flutter/foundation.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

enum SoundCue { rifle, pistol, shotgun, sniper, reload, hit, kill, step }

class GameAudio {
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
      SoundCue.rifle: 'rifle',
      SoundCue.pistol: 'pistol',
      SoundCue.shotgun: 'shotgun',
      SoundCue.sniper: 'sniper',
      SoundCue.reload: 'reload-rifle',
      SoundCue.hit: 'hit',
      SoundCue.kill: 'ui',
      SoundCue.step: 'step',
    };
    for (final entry in names.entries) {
      final source = await _engine.loadAsset(
        'assets/resources/audio/${entry.value}.ogg',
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
      volume: volume * (cue == SoundCue.step ? footstepsVolume : effectsVolume),
    );
  }

  void stop() {
    if (_ready && !_disposed) _engine.stopAll();
  }

  void dispose() {
    _disposed = true;
    _ready = false;
    if (_engine.isInitialized) _engine.deinit();
  }
}
