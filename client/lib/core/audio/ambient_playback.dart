import '../levels/level_manifest.dart';

/// Keeps one ambient loop alive across ticks and zones sharing the same clip.
class AmbientPlayback<H> {
  AmbientPlayback({
    required this._play,
    required this._stop,
    required this._setVolume,
  });
  final H Function(String, double) _play;
  final void Function(H) _stop;
  final void Function(H, double) _setVolume;
  H? _handle;
  String? _asset;
  double _volume = 0;

  void sync(LevelAudioZone? zone, {required double gain}) {
    if (zone == null || !gain.isFinite || gain <= 0 || zone.volume == 0) {
      stop();
      return;
    }
    final volume = (gain * zone.volume).clamp(0.0, 1.0);
    final handle = _handle;
    if (_asset != zone.asset || handle == null) {
      stop();
      _handle = _play(zone.asset, volume);
      _asset = zone.asset;
      _volume = volume;
    } else if ((volume - _volume).abs() > 1e-6) {
      _setVolume(handle, volume);
      _volume = volume;
    }
  }

  void stop() {
    final handle = _handle;
    _handle = null;
    _asset = null;
    if (handle != null) _stop(handle);
  }
}
