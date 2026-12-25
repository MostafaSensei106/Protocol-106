import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import '../../../core/physics/ballistic_body.dart';
import '../../../core/rendering/game_scene_space.dart';
import 'arena_layout.dart';
import 'range_environment.dart';
import 'training_grenade.dart';
import 'weapon_state.dart';

class _Casing {
  _Casing(this.node);
  final Node node;
  BallisticBody? body;
  WeaponType type = WeaponType.rifle;
  int bouncesPlayed = 0;
  double age = 5;
}

/// Bounded effect pools keep firing and smoke from growing scene complexity.
class CombatEffects {
  final _casings = <_Casing>[];
  final _grenades = <int, Node>{}, _smoke = <int, Node>{};
  final _emitters = <int, List<ParticleEmitterComponent>>{};
  int _cursor = 0;
  late Scene _scene;
  late TextureSource _smokeTexture;
  late Node _flashTemplate, _smokeTemplate;
  final _spritePath = 'assets/resources/particles/smoke_volume.png';
  Future<void> load(Scene scene) async {
    _scene = scene;
    _smokeTexture = await loadTexture(_spritePath);
    _flashTemplate = GameSceneSpace.imported(
      await loadScene('assets/resources/models/flashbang_west.glb'),
    );
    _smokeTemplate = GameSceneSpace.imported(
      await loadScene('assets/resources/models/smoke_west.glb'),
    );
    final brass = rangeColor(.62, .38, .10, metallic: .8, roughness: .28);
    final geometry = CylinderGeometry(
      bottomRadius: .006,
      topRadius: .006,
      height: .026,
      radialSegments: 8,
    );
    for (var i = 0; i < 32; i++) {
      final node = Node(name: 'spent casing $i', mesh: Mesh(geometry, brass))
        ..visible = false
        ..raycastable = false
        ..shadowCastingMode = ShadowCastingMode.off;
      scene.add(node);
      _casings.add(_Casing(node));
    }
  }

  void eject(
    vm.Vector3 at,
    vm.Vector3 right,
    vm.Vector3 forward,
    WeaponType type,
    int shot,
  ) {
    final shell = _casings[_cursor++ % _casings.length];
    final spread = (shot % 5 - 2) * 0.12;
    shell.body = BallisticBody(
      at.clone(),
      right * (1.45 + (shot % 3) * .22) +
          vm.Vector3(0, 1.6 + (shot % 4) * .12, 0) -
          forward * (.45 + spread),
      radius: .012,
    );
    shell.type = type;
    shell.bouncesPlayed = 0;
    shell.age = 0;
    shell.node
      ..visible = true
      ..position = at
      ..scale = type == WeaponType.shotgun
          ? vm.Vector3(1.4, 1.6, 1.4)
          : vm.Vector3.all(1);
  }

  void update(
    double dt,
    List<TrainingGrenade> grenades,
    ArenaLayout arena, {
    void Function(WeaponType type)? onCasingBounce,
  }) {
    dt = dt.clamp(0, .1);
    for (final shell in _casings) {
      shell.age += dt;
      if (shell.body == null || shell.age > 4) {
        shell.node.visible = false;
        continue;
      }
      final body = shell.body!;
      final prevBounces = body.bounces;
      body.step(dt, arena.boxes, floorAt: arena.terrain.height);
      if (body.bounces > prevBounces && shell.bouncesPlayed == 0) {
        shell.bouncesPlayed++;
        onCasingBounce?.call(shell.type);
      }
      shell.node.position = body.position;
      if (body.velocity.length2 > .08) {
        shell.node.rotation = vm.Quaternion.euler(
          shell.age * 13,
          shell.age * 9,
          shell.age * 5,
        );
      }
    }
    final ids = grenades.map((g) => g.id).toSet();
    for (final id in _grenades.keys.where((id) => !ids.contains(id)).toList()) {
      _scene.root.remove(_grenades.remove(id)!);
      final smoke = _smoke.remove(id);
      if (smoke != null) _scene.root.remove(smoke);
      _emitters.remove(id);
    }
    for (final grenade in grenades) {
      final node = _grenades.putIfAbsent(grenade.id, () {
        final template = grenade.type == GrenadeType.flash
            ? _flashTemplate
            : _smokeTemplate;
        final imported = template.clone(),
            bounds = imported.combinedLocalBounds!;
        final scale = .14 / (bounds.max.y - bounds.min.y);
        final frame = Node(name: 'grenade ${grenade.id}')
          ..add(
            Node()
              ..scale = vm.Vector3.all(scale)
              ..add(imported),
          );
        for (final mesh in frame.meshNodes) {
          mesh.raycastable = false;
          mesh.shadowCastingMode = ShadowCastingMode.off;
        }
        _scene.add(frame);
        return frame;
      });
      node.position = grenade.body.position;
      if (!grenade.detonated) {
        node.rotation = vm.Quaternion.euler(
          grenade.age * 6,
          grenade.age * 4,
          0,
        );
      }
      node.visible = !grenade.detonated;
      if (grenade.detonated &&
          grenade.type == GrenadeType.smoke &&
          !_smoke.containsKey(grenade.id)) {
        final cloud = _buildSmokeCloud(
          grenade.body.position + vm.Vector3(0, 1.2, 0),
        );
        _scene.add(cloud.node);
        _smoke[grenade.id] = cloud.node;
        _emitters[grenade.id] = cloud.emitters;
      }
    }
  }

  /// Builds one smoke screen out of several layered emitters instead of a
  /// single sprite cloud: a fast burst that sells the pop, a dense core that
  /// curls and rotates, a slower rolling base, and thin wisps that climb out.
  /// Every sprite dissolves through world geometry (`softDepthFade`), so the
  /// cloud no longer cuts a hard quad edge through walls or the floor.
  ({Node node, List<ParticleEmitterComponent> emitters}) _buildSmokeCloud(
    vm.Vector3 at,
  ) {
    final node = Node(name: 'smoke grenade cloud')..position = at;
    final emitters = <ParticleEmitterComponent>[];

    void layer({
      required String name,
      required ParticleSystem system,
      vm.Vector3? offset,
      double aspect = 1,
    }) {
      final emitter =
          ParticleEmitterComponent(
              system: system,
              material: SpriteMaterial(colorTexture: _smokeTexture)
                ..blending = MaterialBlending.normal
                ..softDepthFade = .45
                ..cameraNearFade = .12,
            )
            ..randomFlipX = true
            ..aspectRatio = aspect;
      node.add(
        Node(name: name)
          ..position = offset ?? vm.Vector3.zero()
          ..addComponent(emitter),
      );
      emitters.add(emitter);
    }

    // A short, fast burst at the moment the canister cracks open.
    layer(
      name: 'smoke burst',
      system: ParticleSystem(
        maxParticles: 24,
        shape: const SphereEmitterShape(radius: .5),
        spawner: Spawner(bursts: [ParticleBurst(time: 0, count: 12)]),
        duration: .6,
        looping: false,
        seed: 3,
        lifetime: const UniformFloat(.45, .8),
        startSize: const UniformFloat(.8, 1.3),
        startSpeed: const UniformFloat(1.6, 3.2),
        startRotation: const UniformFloat(0, math.pi * 2),
        startAngularVelocity: const UniformFloat(-1.2, 1.2),
        gravity: vm.Vector3(0, .35, 0),
        modules: [
          LinearDragModule(2.4),
          const RotationModule(),
          SizeOverLifeModule(
            CurveFloat(ParticleCurve.linear(from: .35, to: 2.2)),
          ),
          _smokeFade(),
        ],
      ),
    );

    // Main volume: large, slow, self-rotating puffs churned by curl noise.
    layer(
      name: 'smoke core',
      system: ParticleSystem(
        maxParticles: 64,
        shape: const SphereEmitterShape(radius: 2.0),
        spawner: Spawner(bursts: [ParticleBurst(time: 0, count: 22)], rate: 7),
        duration: 7,
        looping: false,
        seed: 11,
        lifetime: const UniformFloat(3.4, 4.8),
        startSize: const UniformFloat(2.3, 3.3),
        startSpeed: const UniformFloat(.05, .18),
        startRotation: const UniformFloat(0, math.pi * 2),
        startAngularVelocity: const UniformFloat(-.55, .55),
        gravity: vm.Vector3(0, .07, 0),
        modules: [
          LinearDragModule(.18),
          const RotationModule(),
          TurbulenceModule(
            strength: .42,
            frequency: .5,
            scroll: vm.Vector3(0, .35, 0),
            seed: 11,
          ),
          SizeOverLifeModule(
            CurveFloat(
              ParticleCurve(const [
                ParticleKeyframe(0, .5),
                ParticleKeyframe(.35, 1.0),
                ParticleKeyframe(1, 1.28),
              ]),
            ),
          ),
          _smokeFade(),
        ],
      ),
    );

    // Dense rolling base that spreads outward along the ground.
    layer(
      name: 'smoke floor',
      offset: vm.Vector3(0, -.9, 0),
      aspect: 1.25,
      system: ParticleSystem(
        maxParticles: 44,
        shape: const SphereEmitterShape(radius: 2.4, hemisphere: true),
        spawner: Spawner(bursts: [ParticleBurst(time: 0, count: 14)], rate: 5),
        duration: 6.5,
        looping: false,
        seed: 23,
        lifetime: const UniformFloat(3.8, 5.2),
        startSize: const UniformFloat(1.5, 2.3),
        startSpeed: const UniformFloat(.22, .55),
        startRotation: const UniformFloat(0, math.pi * 2),
        startAngularVelocity: const UniformFloat(-.4, .4),
        gravity: vm.Vector3(0, .02, 0),
        modules: [
          LinearDragModule(.85),
          const RotationModule(),
          TurbulenceModule(
            strength: .3,
            frequency: .7,
            scroll: vm.Vector3(.2, .1, -.2),
            seed: 23,
          ),
          SizeOverLifeModule(
            CurveFloat(ParticleCurve.linear(from: .45, to: 1.35)),
          ),
          _smokeFade(),
        ],
      ),
    );

    // Thin wisps that climb and thin out above the mass.
    layer(
      name: 'smoke wisps',
      aspect: .8,
      system: ParticleSystem(
        maxParticles: 26,
        shape: const ConeEmitterShape(angle: .42, radius: 1.7),
        spawner: Spawner(bursts: [ParticleBurst(time: 0, count: 8)], rate: 3),
        duration: 7,
        looping: false,
        seed: 37,
        lifetime: const UniformFloat(4.0, 5.6),
        startSize: const UniformFloat(.7, 1.2),
        startSpeed: const UniformFloat(.28, .5),
        startRotation: const UniformFloat(0, math.pi * 2),
        startAngularVelocity: const UniformFloat(-.7, .7),
        gravity: vm.Vector3(0, .12, 0),
        modules: [
          LinearDragModule(.12),
          const RotationModule(),
          TurbulenceModule(
            strength: .5,
            frequency: .8,
            scroll: vm.Vector3(0, .5, 0),
            seed: 37,
          ),
          SizeOverLifeModule(
            CurveFloat(ParticleCurve.linear(from: .5, to: 1.6)),
          ),
          _smokeFade(),
        ],
      ),
    );

    return (node: node, emitters: emitters);
  }

  /// Fades a smoke sprite in from nothing, holds a dense middle, and thins out
  /// to fully transparent so the cloud never pops in or out.
  static ColorOverLifeModule _smokeFade() => ColorOverLifeModule(
    GradientColor(
      ColorGradient([
        ColorStop(0, vm.Vector4(.48, .52, .49, 0)),
        ColorStop(.14, vm.Vector4(.49, .53, .5, .82)),
        ColorStop(.7, vm.Vector4(.51, .55, .52, .74)),
        ColorStop(1, vm.Vector4(.54, .57, .55, 0)),
      ]),
    ),
  );

  void pause(bool paused) {
    for (final group in _emitters.values) {
      for (final emitter in group) {
        emitter.paused = paused;
      }
    }
  }

  void dispose() {
    unawaited(releaseTexture(_spritePath));
  }
}
