import 'dart:async';

import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

class WeaponEffects {
  final _bursts = <_Burst>[];
  final _textures = <String>[];
  late _Burst _muzzle;
  final _smoke = <_Burst>[], _sparks = <_Burst>[];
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
      texture('smoke_04'),
      texture('spark_01'),
    ]);
    _muzzle = _create(
      'muzzle flame',
      images[0],
      count: 2,
      lifetime: 0.045,
      size: 0.17,
      speed: 0,
      color: vm.Vector4(3.8, 1.7, 0.45, 1),
    );
    weaponRig.add(_muzzle.node);
    for (var i = 0; i < 4; i++) {
      final smoke = _create(
        'muzzle vapor $i',
        images[1],
        count: 3,
        lifetime: 0.65,
        size: 0.07,
        speed: 0.12,
        color: vm.Vector4(0.18, 0.19, 0.2, 0.7),
        growth: 5,
        gravity: vm.Vector3(0, 0.5, 0),
      );
      final spark = _create(
        'impact sparks $i',
        images[2],
        count: 7,
        lifetime: 0.23,
        size: 0.045,
        speed: 2.1,
        color: vm.Vector4(3.5, 1.4, 0.2, 1),
        gravity: vm.Vector3(0, -4, 0),
      );
      _smoke.add(smoke);
      _sparks.add(spark);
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
    double growth = 0,
    vm.Vector3? gravity,
  }) {
    final system = ParticleSystem(
      maxParticles: 16,
      shape: const SphereEmitterShape(radius: 0.01),
      spawner: Spawner(bursts: [ParticleBurst(time: 0, count: count)]),
      looping: false,
      duration: 0.05,
      lifetime: ConstantFloat(lifetime),
      startSize: ConstantFloat(size),
      startSpeed: UniformFloat(speed * 0.5, speed),
      startRotation: const UniformFloat(0, 6.28),
      gravity: gravity,
      modules: [
        SizeOverLifeModule(
          CurveFloat(ParticleCurve.linear(from: 1, to: growth)),
        ),
        ColorOverLifeModule(
          GradientColor(
            ColorGradient([
              ColorStop(0, color),
              ColorStop(1, vm.Vector4(color.x, color.y, color.z, 0)),
            ]),
          ),
        ),
      ],
    );
    // Kenney's original sprite RGB is authored on black for additive blending.
    final material = SpriteMaterial(colorTexture: texture)
      ..blendMode = SpriteBlendMode.additive
      ..cameraNearFade = 0.05;
    final emitter = ParticleEmitterComponent(system: system, material: material)
      ..paused = true;
    final node = Node(name: name)
      ..shadowCastingMode = ShadowCastingMode.off
      ..addComponent(emitter);
    final burst = _Burst(node, emitter);
    _bursts.add(burst);
    return burst;
  }

  void fire(vm.Vector3 muzzleLocal, vm.Vector3 muzzleWorld, vm.Vector3? hit) {
    if (!enabled) return;
    _muzzle.trigger(muzzleLocal);
    final index = _cursor++ % _smoke.length;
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
