import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart';

import '../settings/game_settings.dart';
import 'sky_clock.dart';

final class SceneSky implements SunSky {
  SceneSky(this.source);
  final PreprocessedSky source;
  final clock = SkyClock();
  GameSettings? _settings;
  double _sunStrength = 2;
  double _overcast = 0;

  @override
  Vector3 get sunDirection => clock.sunDirection;
  @override
  Vector3 get sunLightColor => clock.sunColor;
  @override
  double get sunLightIntensity =>
      _sunStrength * clock.sunlight * (1 - _overcast * .9);

  void update(double dt, GameSettings settings) {
    if (_settings?.skyPreset != settings.skyPreset ||
        _settings?.timeOfDay != settings.timeOfDay) {
      clock.reset(settings.timeOfDay);
    }
    _settings = settings;
    _sunStrength = settings.sunLight;
    _overcast = settings.skyPreset.overcastAmount;
    clock.advance(
      dt,
      cycle: settings.dayCycle,
      dayMinutes: settings.dayMinutes,
    );
    final sun = sunDirection;
    final drift = clock.cloudSeconds * settings.cloudSpeed * .012;
    source.parameters
      ..setFloat('cloud_steps', switch (settings.graphicsPreset) {
        GraphicsPreset.low => 20,
        GraphicsPreset.balanced => 32,
        GraphicsPreset.high => 48,
      })
      ..setVec4('solar', Vector4(sun.x, sun.y, sun.z, clock.daylight))
      ..setVec4(
        'weather',
        Vector4(settings.skyPreset.coverage, _overcast, drift, drift * .37),
      )
      ..setVec4(
        'sun_tint',
        Vector4(
          sunLightColor.x,
          sunLightColor.y,
          sunLightColor.z,
          clock.warmth,
        ),
      );
  }
}
