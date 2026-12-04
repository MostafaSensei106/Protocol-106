import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import 'weapon_state.dart';

class WeaponEffects {
  final _bursts = <_Burst>[];
  final _textures = <String>[];
  late _Burst _muzzle;
  final _muzzleSparks = <_Burst>[], _smoke = <_Burst>[], _sparks = <_Burst>[];
  int _cursor = 0;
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
    _muzzle = _create(
      'muzzle flame',
      images[0],
      count: 3,
      lifetime: 0.075,
      size: 0.24,
      speed: 0,
      color: vm.Vector4(5.5, 2.5, 0.7, 1),
      endSizeScale: 0.25,
      endAlpha: 0.0,
    );
    weaponRig.add(_muzzle.node);
    for (var i = 0; i < 4; i++) {
      final muzzleSpark = _create(
        'muzzle sparks $i',
        images[2],
        count: 6,
        lifetime: 0.09,
        size: 0.026,
        speed: 5.5,
        color: vm.Vector4(5.0, 2.2, 0.55, 1),
        endSizeScale: 0.3,
        shape: const ConeEmitterShape(angle: 0.34, radius: 0.008),
        velocityStretched: true,
      );
      final smoke = _create(
        'muzzle vapor $i',
        images[1],
        count: 3,
        lifetime: 0.72,
        size: 0.075,
        speed: 0.16,
        color: vm.Vector4(0.62, 0.64, 0.66, 0.34),
        endSizeScale: 4.5,
        gravity: vm.Vector3(0, 0.55, 0),
        additive: false,
      );
      final spark = _create(
        'impact sparks $i',
        images[2],
        count: 10,
        lifetime: 0.24,
        size: 0.04,
        speed: 3.1,
        color: vm.Vector4(4.2, 1.7, 0.3, 1),
        endSizeScale: 0.15,
        gravity: vm.Vector3(0, -5, 0),
        velocityStretched: true,
      );
      _muzzleSparks.add(muzzleSpark);
      _smoke.add(smoke);
      _sparks.add(spark);
      scene.add(muzzleSpark.node);
      scene.add(smoke.node);
      scene.add(spark.node);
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
  }) {
    final system = ParticleSystem(
      maxParticles: 16,
      shape: shape,
      spawner: Spawner(bursts: [ParticleBurst(time: 0, count: count)]),
      looping: false,
      duration: math.max(0.08, lifetime),
      fixedStep: 1.0 / 120.0,
      lifetime: UniformFloat(lifetime * 0.85, lifetime),
      startSize: UniformFloat(size * 0.85, size * 1.15),
      startSpeed: UniformFloat(speed * 0.55, speed),
      startRotation: const UniformFloat(0, 6.28),
      gravity: gravity,
      modules: [
        SizeOverLifeModule(
          CurveFloat(ParticleCurve.linear(from: 1, to: endSizeScale)),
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
    // blends as a black plate. The vapor uses an alpha-masked puff instead.
    final material = SpriteMaterial(colorTexture: texture)
      ..blendMode = additive ? SpriteBlendMode.additive : SpriteBlendMode.alpha
      ..cameraNearFade = 0.04;
    final emitter = ParticleEmitterComponent(system: system, material: material)
      ..paused = true;
    if (velocityStretched) {
      emitter.facing = BillboardFacing.velocityStretched;
      emitter.velocityStretch = 0.03;
    }
    final node = Node(name: name)
      ..shadowCastingMode = ShadowCastingMode.off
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
    _muzzle.node.scale = vm.Vector3.all(flashScale);
    _muzzle.trigger(muzzleLocal);
    final index = _cursor++ % _smoke.length;
    final sparkNode = _muzzleSparks[index];
    if (forward.length2 > 1e-6) {
      sparkNode.node.rotation = vm.Quaternion.fromTwoVectors(
        vm.Vector3(0, 1, 0),
        forward.normalized(),
      );
    }
    sparkNode.trigger(muzzleWorld);
    _smoke[index].trigger(muzzleWorld);
    if (hit != null) _sparks[index].trigger(hit);
  }

  void pause(bool paused) {
    for (final burst in _bursts) {
      burst.emitter.paused = paused || !burst.started;
    }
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
