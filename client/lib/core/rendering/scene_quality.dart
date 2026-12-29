import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart';

import '../settings/game_settings.dart';

/// Feature switches remain independent; presets choose their work budgets.
void applySceneQuality(Scene scene, GameSettings settings) {
  final low = settings.graphicsPreset == GraphicsPreset.low;
  final high = settings.graphicsPreset == GraphicsPreset.high;
  scene.renderScale = settings.renderScale;
  scene.renderQuality
    ..tier = low
        ? RenderQualityTier.low
        : high
        ? RenderQualityTier.high
        : RenderQualityTier.medium
    ..adaptive = settings.adaptiveQuality
    ..targetFrameRate = settings.frameRateLimit.toDouble()
    ..minRenderScale = .65;
  scene.antiAliasingMode = switch (settings.smoothing) {
    EdgeSmoothing.off => AntiAliasingMode.none,
    EdgeSmoothing.fxaa => AntiAliasingMode.fxaa,
    EdgeSmoothing.smaa => AntiAliasingMode.smaa,
    EdgeSmoothing.msaa => AntiAliasingMode.msaa,
  };
  scene.toneMapping = ToneMappingMode.aces;
  applyGlobalIllumination(scene.globalIllumination, settings);
  applySurfaceEffects(
    scene.ambientOcclusion,
    scene.screenSpaceReflections,
    scene.sunLight,
    settings,
  );
}

void applySurfaceEffects(
  AmbientOcclusionSettings occlusion,
  ScreenSpaceReflectionsSettings reflections,
  SunLight? sun,
  GameSettings settings,
) {
  final low = settings.graphicsPreset == GraphicsPreset.low;
  final high = settings.graphicsPreset == GraphicsPreset.high;
  occlusion
    ..enabled = settings.ambientOcclusion
    ..intensity = settings.aoIntensity
    ..radius = settings.aoRadius
    ..method = high
        ? AmbientOcclusionMethod.groundTruth
        : AmbientOcclusionMethod.obscurance
    ..sampleCount = low ? 8 : 16
    ..sliceCount = 3
    ..stepsPerSlice = 3
    ..halfResolution = !high
    ..depthMipChain = high
    ..indirectLight = 0;
  reflections
    ..enabled = settings.screenReflections
    ..intensity = settings.reflectionIntensity
    ..replaceEnvironmentSpecular = true
    ..resolutionScale = low
        ? .35
        : high
        ? .75
        : .5
    ..maxSteps = low
        ? 24
        : high
        ? 80
        : 48
    ..stride = low
        ? 12
        : high
        ? 4
        : 8
    ..maxDistance = high ? 24 : 12
    ..thickness = .18;
  if (sun != null) {
    sun.castsShadow = settings.shadows;
    sun.shadowMaxDistance = high ? 38 : 26;
    sun.shadowCascadeCount = low ? 1 : 2;
    sun.shadowMapResolution = high
        ? 2048
        : low
        ? 512
        : 1024;
    sun.contactShadows = settings.shadows && settings.contactShadows;
  }
}

/// Live, screen-injected probes. Baked fields are a separate content pipeline.
void applyGlobalIllumination(
  GlobalIlluminationSettings gi,
  GameSettings settings,
) {
  final high = settings.graphicsPreset == GraphicsPreset.high;
  gi
    ..enabled = settings.globalIllumination
    ..volumeMode = IrradianceVolumeMode.followCamera
    ..resolution = high ? Vector3(12, 6, 12) : Vector3(8, 4, 8)
    ..extents = Vector3(15, 7.5, 15)
    ..intensity = .8
    ..hysteresis = .9
    ..visibility = .8
    ..visibilityBias = .05
    ..probeUpdateBudget = 0
    ..injectionResolution = IrradianceInjectionResolution.eighth
    ..fireflyClamp = 6
    ..emissiveGiBoost = 1
    ..updateWhenIdleOnly = false
    ..bakeOnly = false;
}
