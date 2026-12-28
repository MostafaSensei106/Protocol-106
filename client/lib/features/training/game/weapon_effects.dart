import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import 'weapon_state.dart';
import 'shot_impact.dart';

/// Muzzle, impact, and vapor effects.
///
/// The flash is stacked from engine-native layers instead of one flat billboard:
/// a hot core, a soft additive bloom, and a forward jet that stretches along the
/// shot. Every sprite dissolves through nearby geometry with `softDepthFade`, so
/// the shot no longer reads as a cardboard cut-out poking through the barrel.
class WeaponEffects {
  final _bursts = <_Burst>[];
  final _textures = <String>[];
  late _Burst _muzzle, _glow;
  final _muzzleSparks = <_Burst>[],
      _vapor = <_Burst>[],
      _impacts = <_Burst>[],
      _jets = <_Burst>[];
  int _cursor = 0;
  int _impactCursor = 0, _markCursor = 0;
  final _surfaceBursts = <ImpactSurface, List<_Burst>>{};
  final _marks = <Node>[];
  bool enabled = true;

  Future<void> load(Scene scene, Node weaponRig) async {
    Future<TextureSource> texture(String name) async {
      final path = 'assets/resources/particles/$name.png';
      final value = await loadTexture(path);
      _textures.add(path);
      return value;
    }

    final images = await Future.wait([
      texture('muzzle_02'),
      texture('smoke_volume'),
      texture('spark_01'),
    ]);
    final flame = images[0], puff = images[1], spark = images[2];

    _muzzle = _create(
      'muzzle core flame',
      flame,
      count: 2,
      lifetime: 0.055,
      size: 0.2,
      speed: 0,
      color: vm.Vector4(7.2, 3.1, 0.85, 1),
      endSizeScale: 0.3,
      endAlpha: 0,
      softDepthFade: 0.05,
      aspectRatio: 1.35,
      randomFlip: true,
      spin: 11,
      seed: 17,
    );
    weaponRig.add(_muzzle.node);

    // A wider, dimmer halo sells the flash as light rather than a texture.
    _glow = _create(
      'muzzle bloom',
      flame,
      count: 1,
      lifetime: 0.09,
      size: 0.4,
      speed: 0,
      color: vm.Vector4(2.6, 1.1, 0.28, 0.55),
      endSizeScale: 1.45,
      endAlpha: 0,
      softDepthFade: 0.22,
      randomFlip: true,
      spin: 3,
      punch: true,
      seed: 41,
    );
    weaponRig.add(_glow.node);

    for (var i = 0; i < 4; i++) {
      _muzzleSparks.add(
        _create(
          'muzzle sparks $i',
          spark,
          count: 6,
          lifetime: 0.11,
          size: 0.024,
          speed: 5.5,
          color: vm.Vector4(5.0, 2.2, 0.55, 1),
          endSizeScale: 0.25,
          shape: const ConeEmitterShape(angle: 0.34, radius: 0.008),
          velocityStretched: true,
          drag: 2.4,
          softDepthFade: 0.04,
          seed: 7 + i,
        ),
      );
      // Turbulent, self-rotating vapor lingers where the shot punched out.
      _vapor.add(
        _create(
          'muzzle vapor $i',
          puff,
          count: 3,
          lifetime: 0.9,
          size: 0.07,
          speed: 0.22,
          color: vm.Vector4(0.6, 0.62, 0.64, 0.32),
          endSizeScale: 6.2,
          endAlpha: 0,
          gravity: vm.Vector3(0, 0.5, 0),
          additive: false,
          softDepthFade: 0.18,
          randomFlip: true,
          spin: 0.7,
          drag: 0.9,
          turbulence: 0.16,
          turbulenceFrequency: 1.6,
          turbulenceScroll: vm.Vector3(0, 0.4, 0),
          seed: 23 + i,
        ),
      );
      _impacts.add(
        _create(
          'impact sparks $i',
          spark,
          count: 10,
          lifetime: 0.26,
          size: 0.04,
          speed: 3.1,
          shape: const ConeEmitterShape(angle: .9, radius: .01),
          color: vm.Vector4(4.2, 1.7, 0.3, 1),
          endSizeScale: 0.12,
          gravity: vm.Vector3(0, -5, 0),
          velocityStretched: true,
          drag: 1.1,
          softDepthFade: 0.05,
          seed: 61 + i,
        ),
      );
      scene.add(_muzzleSparks[i].node);
      scene.add(_vapor[i].node);
      scene.add(_impacts[i].node);
    }

    _surfaceBursts[ImpactSurface.metal] = _impacts;
    for (final surface in ImpactSurface.values.where(
      (value) => value != ImpactSurface.metal,
    )) {
      final color = switch (surface) {
        ImpactSurface.wood => vm.Vector4(.37, .24, .12, .8),
        ImpactSurface.glass => vm.Vector4(.5, .75, .8, .65),
        ImpactSurface.rubber => vm.Vector4(.08, .09, .1, .55),
        ImpactSurface.soil => vm.Vector4(.26, .21, .15, .55),
        _ => vm.Vector4(.5, .48, .43, .6),
      };
      _surfaceBursts[surface] = List.generate(4, (i) {
        final burst = _create(
          '$surface debris $i',
          puff,
          count: surface == ImpactSurface.rubber ? 3 : 7,
          lifetime: surface == ImpactSurface.glass ? .22 : .5,
          size: surface == ImpactSurface.glass ? .018 : .055,
          speed: surface == ImpactSurface.glass ? 1.8 : .8,
          color: color,
          additive: false,
          endSizeScale: 3.2,
          gravity: vm.Vector3(0, -.45, 0),
          shape: const ConeEmitterShape(angle: .75, radius: .012),
          softDepthFade: .08,
          randomFlip: true,
          spin: 1.3,
          drag: 1.8,
          seed: 137 + surface.index * 7 + i,
        );
        scene.add(burst.node);
        return burst;
      });
    }
    final markGeometry = DiscGeometry(radius: .035, segments: 12);
    final markMaterial = PhysicallyBasedMaterial()
      ..baseColorFactor = vm.Vector4(.022, .025, .027, 1)
      ..roughnessFactor = 1
      ..depthLayer = 2
      ..doubleSided = true;
    for (var i = 0; i < 48; i++) {
      final node =
          Node(
              name: 'pooled bullet mark $i',
              mesh: Mesh(markGeometry, markMaterial),
            )
            ..visible = false
            ..raycastable = false
            ..shadowCastingMode = ShadowCastingMode.off;
      _marks.add(node);
      scene.add(node);
    }

    // Two pooled forward jets: a fast flame tongue that leaves the barrel.
    for (var i = 0; i < 2; i++) {
      _jets.add(
        _create(
          'muzzle jet $i',
          flame,
          count: 5,
          lifetime: 0.075,
          size: 0.05,
          speed: 3.4,
          color: vm.Vector4(6.4, 2.6, 0.6, 1),
          endSizeScale: 0.25,
          shape: const ConeEmitterShape(angle: 0.14, radius: 0.01),
          velocityStretched: true,
          velocityStretch: 0.06,
          softDepthFade: 0.05,
          seed: 97 + i,
        ),
      );
      scene.add(_jets[i].node);
    }
  }

  _Burst _create(
    String name,
    TextureSource texture, {
    required int count,
    required double lifetime,
    required double size,
    required double speed,
    required vm.Vector4 color,
    double endSizeScale = 0,
    double endAlpha = 0,
    vm.Vector3? gravity,
    EmitterShape shape = const SphereEmitterShape(radius: 0.01),
    bool additive = true,
    bool velocityStretched = false,
    double velocityStretch = 0.03,
    double softDepthFade = 0,
    double aspectRatio = 1,
    bool randomFlip = false,
    double spin = 0,
    double drag = 0,
    double turbulence = 0,
    double turbulenceFrequency = 1,
    vm.Vector3? turbulenceScroll,
    bool punch = false,
    int seed = 0,
  }) {
    final system = ParticleSystem(
      maxParticles: math.max(8, count * 2),
      shape: shape,
      spawner: Spawner(bursts: [ParticleBurst(time: 0, count: count)]),
      looping: false,
      duration: math.max(0.08, lifetime),
      fixedStep: 1.0 / 120.0,
      seed: seed,
      lifetime: UniformFloat(lifetime * 0.85, lifetime),
      startSize: UniformFloat(size * 0.85, size * 1.15),
      startSpeed: UniformFloat(speed * 0.55, speed),
      startRotation: const UniformFloat(0, 6.28),
      startAngularVelocity: UniformFloat(-spin, spin),
      gravity: gravity,
      modules: [
        if (drag > 0) LinearDragModule(drag),
        if (turbulence > 0)
          TurbulenceModule(
            strength: turbulence,
            frequency: turbulenceFrequency,
            scroll: turbulenceScroll,
            seed: seed,
          ),
        if (spin != 0) const RotationModule(),
        SizeOverLifeModule(
          CurveFloat(
            punch
                ? ParticleCurve(const [
                    ParticleKeyframe(0, 1),
                    ParticleKeyframe(0.28, 1.18),
                    ParticleKeyframe(1, 0),
                  ])
                : ParticleCurve.linear(from: 1, to: endSizeScale),
          ),
        ),
        ColorOverLifeModule(
          GradientColor(
            ColorGradient([
              ColorStop(0, color),
              ColorStop(1, vm.Vector4(color.x, color.y, color.z, endAlpha)),
            ]),
          ),
        ),
      ],
    );
    // Kenney's additive sprites are authored on opaque black, which alpha
    // blends as a black plate. Alpha-masked puffs use the volume texture.
    final material = SpriteMaterial(colorTexture: texture)
      ..blending = additive
          ? MaterialBlending.additive
          : MaterialBlending.normal
      ..softDepthFade = softDepthFade
      ..cameraNearFade = 0.04;
    final emitter = ParticleEmitterComponent(system: system, material: material)
      ..paused = true
      ..aspectRatio = aspectRatio
      ..randomFlipX = randomFlip;
    if (velocityStretched) {
      emitter.facing = BillboardFacing.velocityStretched;
      emitter.velocityStretch = velocityStretch;
    }
    final node = Node(name: name)
      ..shadowCastingMode = ShadowCastingMode.off
      ..raycastable = false
      ..addComponent(emitter);
    final burst = _Burst(node, emitter);
    _bursts.add(burst);
    return burst;
  }

  void fire(
    vm.Vector3 muzzleLocal,
    vm.Vector3 muzzleWorld,
    vm.Vector3 forward,
    WeaponType type,
    vm.Vector3? hit,
  ) {
    if (!enabled) return;
    final flashScale = switch (type) {
      WeaponType.shotgun || WeaponType.sniper => 1.35,
      WeaponType.pistol || WeaponType.smg => 0.8,
      _ => 1.0,
    };
    _muzzle
      ..node.scale = vm.Vector3.all(flashScale)
      ..trigger(muzzleLocal);
    _glow
      ..node.scale = vm.Vector3.all(flashScale)
      ..trigger(muzzleLocal);
    final aim = forward.length2 > 1e-6
        ? vm.Quaternion.fromTwoVectors(
            vm.Vector3(0, 1, 0),
            forward.normalized(),
          )
        : null;
    final index = _cursor++ % _vapor.length;
    final sparkNode = _muzzleSparks[index];
    final jet = _jets[_cursor % _jets.length];
    if (aim != null) {
      sparkNode.node.rotation = aim;
      jet.node.rotation = aim;
    }
    sparkNode.trigger(muzzleWorld);
    jet.trigger(muzzleWorld);
    _vapor[index].trigger(muzzleWorld);
    if (hit != null) _impacts[index].trigger(hit);
  }

  void pause(bool paused) {
    for (final burst in _bursts) {
      burst.emitter.paused = paused || !burst.started;
    }
  }

  void impact(ShotImpact hit) {
    if (!enabled) return;
    final normal = hit.normal.length2 > 1e-6
        ? hit.normal.normalized()
        : vm.Vector3(0, 1, 0);
    final at = hit.position + normal * .018;
    final pool = _surfaceBursts[hit.surface]!;
    final burst = pool[_impactCursor++ % pool.length];
    burst.node.rotation = vm.Quaternion.fromTwoVectors(
      vm.Vector3(0, 1, 0),
      normal,
    );
    burst.trigger(at);
    if (hit.leavesMark) {
      final mark = _marks[_markCursor++ % _marks.length];
      mark
        ..position = hit.position + normal * .004
        ..rotation = vm.Quaternion.fromTwoVectors(vm.Vector3(0, 1, 0), normal)
        ..visible = true;
    }
  }

  void reset() {
    for (final burst in _bursts) {
      burst.started = false;
      burst.emitter.system.reset();
      burst.emitter.paused = true;
    }
    for (final mark in _marks) {
      mark.visible = false;
    }
    _cursor = _impactCursor = _markCursor = 0;
  }

  void dispose() {
    for (final path in _textures) {
      unawaited(releaseTexture(path));
    }
    _textures.clear();
  }
}

class _Burst {
  _Burst(this.node, this.emitter);
  final Node node;
  final ParticleEmitterComponent emitter;
  bool started = false;

  void trigger(vm.Vector3 position) {
    started = true;
    node.position = position;
    emitter.system.reset();
    emitter.paused = false;
  }
}
