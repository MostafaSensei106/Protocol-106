import 'package:flutter_test/flutter_test.dart';
import 'package:protocol106_client/core/audio/ambient_playback.dart';
import 'package:protocol106_client/core/levels/level_manifest.dart';
import 'package:vector_math/vector_math.dart';

LevelAudioZone _zone(String asset, {double volume = .5}) => (
  id: asset,
  center: Vector3.zero(),
  size: Vector3.all(4),
  asset: asset,
  volume: volume,
  priority: 0,
);

void main() {
  test('An ambient voice stays alive across ticks and only changes gain when needed', () {
    var plays = 0, stops = 0;
    final volumes = <double>[];
    final audio = AmbientPlayback<int>(
      play: (_, v) {
        plays++;
        volumes.add(v);
        return plays;
      },
      stop: (_) => stops++,
      setVolume: (_, v) => volumes.add(v),
    );
    for (var i = 0; i < 120; i++) {
      audio.sync(_zone('a'), gain: .8);
    }
    expect(plays, 1);
    expect(stops, 0);
    expect(volumes, [.4]);
    audio.sync(_zone('a', volume: .25), gain: .8);
    expect(plays, 1);
    expect(volumes, [.4, .2]);
    audio.stop();
    audio.stop();
    expect(stops, 1);
    audio.sync(_zone('a'), gain: .8);
    expect(plays, 2);
  });

  test('Source switches stop the old voice; leaving a zone or muting stops playback', () {
    final calls = <String>[];
    final audio = AmbientPlayback<String>(
      play: (asset, _) {
        calls.add('play $asset');
        return asset;
      },
      stop: (h) => calls.add('stop $h'),
      setVolume: (_, _) {},
    );
    audio.sync(_zone('a'), gain: 1);
    audio.sync(_zone('b'), gain: 1);
    audio.sync(null, gain: 1);
    audio.sync(_zone('b'), gain: 0);
    expect(calls, ['play a', 'stop a', 'play b', 'stop b']);
    audio.sync(_zone('b'), gain: 1);
    audio.sync(_zone('b'), gain: double.nan);
    expect(calls.sublist(4), ['play b', 'stop b']);
  });
}
