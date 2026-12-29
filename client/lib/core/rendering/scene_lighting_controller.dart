import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import '../settings/game_settings.dart';
import 'game_scene_space.dart';
import 'lighting_definition.dart';
import 'local_volumetric_fog.dart';
import 'scene_quality.dart';
import 'scene_sky.dart';

class LightingFrame {
  const LightingFrame({
    required this.sunDirection,
    required this.daylight,
    required this.nightGain,
    required this.exposureEv,
    required this.budget,
  });
  final vm.Vector3 sunDirection;
  final double daylight, nightGain, exposureEv;
  final LightingBudget budget;
}

class _RigLight {
  _RigLight(this.definition, this.node, {this.point, this.spot, this.rect});
  final RigLightDefinition definition;
  final Node node;
  final PointLight? point;
  final SpotLightComponent? spot;
  final RectAreaLight? rect;
  bool selectedShadow = false;
  void setIntensity(double value) {
    point?.intensity = value;
    spot?.light.intensity = value;
    rect?.intensity = value;
  }
}

class _Emission {
  _Emission(this.material, this.base, this.nightOnly);
  final PhysicallyBasedMaterial material;
  final vm.Vector4 base;
  final bool nightOnly;
}

class _Probe {
  _Probe(this.component);
  final ReflectionProbeComponent component;
  double lastCapture = -100;
}

/// Owns the sky/light/post stack. Geometry and gameplay never drive exposure.
class SceneLightingController {
  SceneLightingController(this.scene, this.sky, this.definition);
  final Scene scene;
  final SceneSky sky;
  final LightingRigDefinition definition;
  final _lights = <_RigLight>[];
  final _emissions = <_Emission>[];
  final _probes = <_Probe>[];
  final _ownedNodes = <Node>[];
  final _excluded = <Node>{};
  LocalVolumetricFogPass? _fog;
  GameSettings? _settings;
  late EnvironmentSettings _look;
  late LightingFrame frame;
  _Probe? _capturing;
  EnvironmentMap? _captureBefore;
  int _captureTicks = 0;
  double _time = 0, _cameraSettled = 0;
  bool paused = false, _disposed = false;

  static Future<LightingRigDefinition> loadDefinition({
    required bool facility,
  }) async {
    if (!facility) return LightingRigDefinition(id: 'imported_level');
    final json = jsonDecode(
      await rootBundle.loadString('assets/data/lighting/range_106.json'),
    );
    return LightingRigDefinition.fromJson(
      Map<String, dynamic>.from(json as Map),
    );
  }

  Future<void> initialize(GameSettings settings) async {
    final air = definition.atmosphere;
    sky.source.parameters.setVec4(
      'air',
      vm.Vector4(air.rayleigh, air.mie, air.turbidity, air.anisotropy),
    );
    sky.update(0, settings);
    scene.skybox = Skybox(sky.source);
    scene.skyEnvironment = _skyBinding(settings);
    scene.sunLight = SunLight(
      sky,
      shadowSoftness: air.shadowSoftness,
      shadowFilter: DirectionalShadowFilter.bilinearPcf,
      shadowAmbientStrength: air.shadowAmbientStrength,
    );
    final authoredLights = [...definition.lights]
      ..sort((a, b) {
        final priority = b.priority.compareTo(a.priority);
        return priority != 0 ? priority : a.id.compareTo(b.id);
      });
    for (final light in authoredLights) {
      addLight(light);
    }
    for (final volume in definition.probes) {
      final probe = ReflectionProbeComponent(
        extents: volume.extents.clone(),
        blendDistance: volume.blendDistance,
        faceResolution: 128,
        priority: 10,
        captureOnActivate: true,
        affectDiffuse: false,
        weight: .65,
        refreshMode: ReflectionProbeRefreshMode.onActivate,
        timeSlice: true,
        near: .1,
        far: 55,
        excludeNodes: _excluded,
      );
      final node = Node(name: 'reflection ${volume.id}')
        ..position = volume.center
        ..addComponent(probe);
      scene.add(node);
      _ownedNodes.add(node);
      _probes.add(_Probe(probe));
    }
    if (definition.fogVolumes.isNotEmpty) {
      final fog = await LocalVolumetricFogPass.load(definition.fogVolumes);
      if (_disposed) {
        fog.dispose();
        return;
      }
      _fog = fog;
      scene.addRenderPass(fog);
    }
    applySettings(settings);
    update(0, vm.Vector3(0, 1.6, -18), settings);
  }

  SkyEnvironment _skyBinding(GameSettings settings) {
    final budget = LightingBudget.forPreset(settings.graphicsPreset);
    return SkyEnvironment(
      sky.source,
      refresh: SkyEnvironmentRefresh.manual,
      faceResolution: budget.probeResolution,
      equirectWidth: budget.probeResolution * 4,
    );
  }

  double _skyAge = 100;

  void excludeFromCaptures(Node node) => _excluded.add(node);

  void bindEmission(
    PhysicallyBasedMaterial material, {
    bool nightOnly = false,
  }) {
    _emissions.add(
      _Emission(material, material.emissiveFactor.clone(), nightOnly),
    );
  }

  void addLight(RigLightDefinition light) {
    final node = Node(name: light.id)..position = light.position;
    _RigLight runtime;
    switch (light.kind) {
      case RigLightKind.point:
        final point = PointLight(
          color: light.color.clone(),
          intensity: 0,
          range: light.range,
          radius: light.radius,
        );
        node.addComponent(PointLightComponent(point));
        runtime = _RigLight(light, node, point: point);
      case RigLightKind.spot:
        final spot = SpotLightComponent(
          SpotLight(
            color: light.color.clone(),
            intensity: 0,
            range: light.range,
            radius: light.radius,
            direction: vm.Vector3(0, 0, -1),
            innerConeAngle: light.innerCone,
            outerConeAngle: light.outerCone,
            cacheStaticShadows: true,
            shadowNormalBias: .025,
            shadowDepthBias: .001,
          ),
        );
        final aim = (light.target - light.position).normalized();
        node.lookAt(
          light.target,
          up: aim.y.abs() > .98 ? vm.Vector3(0, 0, 1) : vm.Vector3(0, 1, 0),
        );
        node.addComponent(spot);
        runtime = _RigLight(light, node, spot: spot);
      case RigLightKind.rect:
        final rect = RectAreaLight(
          color: light.color.clone(),
          intensity: 0,
          range: light.range,
          width: light.width,
          height: light.height,
        );
        final aim = (light.target - light.position).normalized();
        node.lookAt(
          light.target,
          up: aim.y.abs() > .98 ? vm.Vector3(0, 0, 1) : vm.Vector3(0, 1, 0),
        );
        node.addComponent(RectAreaLightComponent(rect));
        runtime = _RigLight(light, node, rect: rect);
    }
    scene.add(node);
    _ownedNodes.add(node);
    _lights.add(runtime);
  }

  void adoptNightSpot(String id, SpotLightComponent spot) {
    final definition = RigLightDefinition(
      id: id,
      kind: RigLightKind.spot,
      position: vm.Vector3.zero(),
      target: vm.Vector3(0, -1, 0),
      color: spot.light.color.clone(),
      intensity: 60,
      range: spot.light.range,
      shadow: true,
      nightOnly: true,
    );
    _lights.add(_RigLight(definition, spot.node, spot: spot));
  }

  void applySettings(GameSettings settings) {
    if (_settings == settings) return;
    final previous = _settings;
    final cut =
        previous != null &&
        (previous.timeOfDay != settings.timeOfDay ||
            previous.skyPreset != settings.skyPreset);
    if (previous?.graphicsPreset != settings.graphicsPreset || cut) {
      scene.skyEnvironment = _skyBinding(settings);
      _skyAge = 100;
      for (final probe in _probes) {
        probe.component.faceResolution = LightingBudget.forPreset(
          settings.graphicsPreset,
        ).probeResolution;
        probe.lastCapture = -100;
      }
      _finishCapture();
    }
    _settings = settings;
    sky.update(0, settings);
    applySceneQuality(scene, settings);
    final globalSky = scene.baseEnvironment?.environment;
    _look = EnvironmentSettings.fromScene(scene)..environment = globalSky;
    // Probe blending must always start from the sky, never last frame's probe.
    scene.baseEnvironment = _look;
    if (cut) {
      scene.invalidateGlobalIllumination();
      scene.autoExposure.reset();
    }
  }

  void update(
    double dt,
    vm.Vector3 legacyEye,
    GameSettings settings, {
    bool animateSky = true,
    bool cameraMoving = false,
  }) {
    if (_disposed) return;
    applySettings(settings);
    final delta = paused || !dt.isFinite ? 0.0 : dt.clamp(0.0, .05);
    _time += delta;
    _cameraSettled = cameraMoving ? 0 : _cameraSettled + delta;
    if (animateSky) sky.update(delta, settings);
    final daylight = sky.clock.daylight, night = sky.clock.nightLightGain;
    final budget = LightingBudget.forPreset(settings.graphicsPreset);
    final sun = sky.sunDirection.clone();
    scene.environmentTransform.transposed().transform(sun);
    var exposureEv = 0.0, fogScale = 1.0;
    for (final volume in definition.postVolumes) {
      final weight = volume.coverage(legacyEye);
      exposureEv += volume.exposureEv * weight;
      fogScale *= 1 + (volume.fogScale - 1) * weight;
    }
    frame = LightingFrame(
      sunDirection: sun,
      daylight: daylight,
      nightGain: night,
      exposureEv: exposureEv,
      budget: budget,
    );
    final visibility = definition.visibility[settings.skyPreset.name] ?? 900;
    final horizon =
        vm.Vector3(.018, .024, .045) * (1 - daylight) +
        vm.Vector3(.55, .68, .84) * daylight;
    final fogColor = switch (settings.fogTint) {
      FogTint.sky => horizon,
      FogTint.cool => vm.Vector3(.39, .51, .59) * (.08 + .92 * daylight),
      FogTint.warm => vm.Vector3(.70, .57, .40) * (.08 + .92 * daylight),
    };
    _look
      ..exposure = settings.exposure * math.pow(2, exposureEv)
      ..environmentIntensity = settings.environmentLight
      ..bloomEnabled = settings.bloom
      ..bloomThreshold = 1.6
      ..bloomIntensity = settings.bloomIntensity
      ..bloomScatter = .5
      ..colorGradingEnabled = true
      ..contrast = settings.contrast
      ..saturation = settings.saturation
      ..temperature = settings.temperature
      ..fogEnabled = settings.fogEnabled
      ..fogMode = FogMode.exponential
      ..fogDensity =
          Fog.visibilityDensity(visibility) *
          (settings.fogDensity / .012) *
          fogScale
      ..fogStart = settings.fogStart / 12 * 25
      ..fogHeight = 1.2
      ..fogHeightFalloff = settings.fogHeightFalloff / .12 * .025
      ..fogMaxOpacity = .75
      ..fogSunInScatter = settings.fogSunScatter
      ..fogSkyColorInfluence = settings.fogTint == FogTint.sky ? 1 : .25
      ..fogColor = fogColor
      ..godRaysEnabled = false
      ..autoExposureEnabled = settings.autoExposure
      ..autoExposureStrength = .35
      ..autoExposureMinEv = -1.25
      ..autoExposureMaxEv = .75 + daylight * .5
      ..autoExposureSpeedUp = 3
      ..autoExposureSpeedDown = 1;
    scene.environmentSettings = _look;
    if (animateSky && !paused) {
      _skyAge += delta;
      if (_skyAge >= budget.skyInterval) {
        scene.skyEnvironment?.invalidate();
        _skyAge = 0;
      }
    }
    final eye = GameSceneSpace.reflect(legacyEye);
    _updateLights(night, settings, budget);
    for (final emission in _emissions) {
      final gain = emission.nightOnly ? night : .35 + .65 * night;
      final base = emission.base;
      emission.material.emissiveFactor = vm.Vector4(
        base.x * gain,
        base.y * gain,
        base.z * gain,
        1,
      );
    }
    _updateProbes(eye, budget);
    final fog = _fog;
    if (fog != null) {
      fog.enabled =
          settings.fogEnabled && settings.volumetricFog && budget.fogSteps > 0;
      fog.steps = budget.fogSteps;
      fog.maxDistance = budget.fogDistance;
      fog.time = _time;
      fog.sunDirection = frame.sunDirection;
      fog.sunRadiance = sky.sunLightColor * sky.sunLightIntensity;
      fog.lights = [
        for (final light in _lights)
          if (light.selectedShadow &&
              light.spot != null &&
              light.definition.scattering > 0)
            FogSpotLight(light.spot!, light.definition.scattering),
      ];
    }
  }

  void _updateLights(
    double night,
    GameSettings settings,
    LightingBudget budget,
  ) {
    for (final light in _lights) {
      final d = light.definition;
      final gain = d.nightOnly ? night : 1 + (d.nightBoost - 1) * night;
      light.setIntensity(d.intensity * gain);
    }
    // The engine already ranks visible shadow casters with stable atlas slots.
    // A second distance gate here used to pop shadows and evict cached tiles.
    for (final light in _lights) {
      light.selectedShadow =
          settings.shadows &&
          budget.localShadows > 0 &&
          light.definition.shadow &&
          light.spot != null &&
          light.spot!.light.intensity > .01;
      final spot = light.spot?.light;
      if (spot != null) {
        spot.castsShadow = light.selectedShadow;
        if (budget.localResolution > 0) {
          spot.shadowMapResolution = budget.localResolution;
        }
      }
    }
  }

  void _finishCapture() {
    _capturing?.component.refreshMode = ReflectionProbeRefreshMode.onDemand;
    _capturing = null;
    _captureBefore = null;
    _captureTicks = 0;
  }

  void _updateProbes(vm.Vector3 eye, LightingBudget budget) {
    for (final probe in _probes) {
      probe.component.affectDiffuse = false;
      if (probe.component.environment != null &&
          probe.component.refreshMode ==
              ReflectionProbeRefreshMode.onActivate) {
        probe.lastCapture = _time;
        probe.component.refreshMode = ReflectionProbeRefreshMode.onDemand;
      }
    }
    if (paused) {
      _finishCapture();
      return;
    }
    final active = _capturing;
    if (_cameraSettled < .35) {
      active?.component.refreshMode = ReflectionProbeRefreshMode.onDemand;
      return;
    }
    if (active != null) {
      active.component.refreshMode = ReflectionProbeRefreshMode.everyFrame;
      _captureTicks++;
      if (!identical(active.component.environment, _captureBefore)) {
        active.lastCapture = _time;
        _finishCapture();
      } else if (_captureTicks > 45) {
        _finishCapture();
      }
      return;
    }
    final due = _probes
        .where(
          (p) =>
              p.component.environment != null &&
              p.component.coverage(eye) > 0 &&
              _time - p.lastCapture >= math.max(3.0, budget.skyInterval * 4),
        )
        .toList();
    due.sort((a, b) => a.lastCapture.compareTo(b.lastCapture));
    if (due.isEmpty) return;
    refreshCaptureExclusions();
    _capturing = due.first;
    _captureBefore = due.first.component.environment;
    due.first.component.refreshMode = ReflectionProbeRefreshMode.everyFrame;
  }

  void refreshCaptureExclusions() {
    _excluded.removeWhere((node) => node.parent == null);
    void excludeParticles(Node node) {
      if (node.getComponent<ParticleEmitterComponent>() != null) {
        _excluded.add(node);
      } else {
        for (final child in node.children) {
          excludeParticles(child);
        }
      }
    }

    excludeParticles(scene.root);
  }

  void setPaused(bool value) {
    paused = value;
    if (value) _finishCapture();
  }

  void resetExposure() => scene.autoExposure.reset();

  void dispose() {
    _disposed = true;
    _finishCapture();
    if (_fog case final pass?) {
      scene.removeRenderPass(pass);
      pass.dispose();
    }
    _fog = null;
    scene.baseEnvironment = null;
    _excluded.clear();
    for (final node in _ownedNodes) {
      scene.root.remove(node);
    }
    _ownedNodes.clear();
    _lights.clear();
    _probes.clear();
    _emissions.clear();
  }
}
