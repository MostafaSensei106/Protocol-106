import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart';

import '../settings/game_settings.dart';

/// One look definition for world lighting, HDR exposure and aerial perspective.
void applySceneAtmosphere(Scene scene, GameSettings settings) {
  scene.exposure = settings.exposure;
  scene.environmentIntensity = settings.environmentLight;
  scene.sunLight?.intensity = settings.sunLight;
  scene.postProcess.bloom
    ..enabled = settings.bloom
    ..threshold = 1.6
    ..intensity = settings.bloomIntensity
    ..scatter = .5;
  scene.postProcess.colorGrading
    ..enabled = true
    ..contrast = settings.contrast
    ..saturation = settings.saturation
    ..temperature = settings.temperature;
  scene.fog
    ..enabled = settings.fogEnabled
    ..mode = FogMode.exponential
    ..density = settings.fogDensity
    ..start = settings.fogStart
    ..height = 1.2
    ..heightFalloff = settings.fogHeightFalloff
    ..maxOpacity = .88
    ..sunInScatter = settings.fogSunScatter
    ..sunInScatterExponent = 12
    ..skyColorInfluence = settings.fogTint == FogTint.sky ? .85 : .25
    ..color = switch (settings.fogTint) {
      FogTint.sky => Vector3(.58, .66, .68),
      FogTint.cool => Vector3(.39, .51, .59),
      FogTint.warm => Vector3(.70, .57, .40),
    };
}
