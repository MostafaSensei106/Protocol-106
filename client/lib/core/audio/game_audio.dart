import 'package:flutter_soloud/flutter_soloud.dart';

enum SoundCue { rifle, pistol, reload, hit, kill, step }

class GameAudio {
  final _engine = SoLoud.instance;
  final _sources = <SoundCue, AudioSource>{};
  bool _ready = false, _disposed = false;
  double volume = 0.45;

  Future<void> initialize() async {
    await _engine.init();
    if (_disposed) {
      _engine.deinit();
      return;
    }
    const names = {
      SoundCue.rifle: 'rifle',
      SoundCue.pistol: 'pistol',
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
  }

  void play(SoundCue cue) {
    final source = _sources[cue];
    if (!_ready || _disposed || source == null || volume == 0) return;
    _engine.play(source, volume: volume * (cue == SoundCue.step ? 0.25 : 0.75));
  }

  void dispose() {
    _disposed = true;
    _ready = false;
    if (_engine.isInitialized) _engine.deinit();
  }
}
