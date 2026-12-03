import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import '../../../core/physics/ballistic_body.dart';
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
  final _emitters = <int, ParticleEmitterComponent>{};
  int _cursor = 0;
  late Scene _scene;
  late TextureSource _smokeTexture;
  late Node _flashTemplate, _smokeTemplate;
  final _spritePath = 'assets/resources/particles/smoke_volume.png';
  Future<void> load(Scene scene) async {
    _scene = scene;
    _smokeTexture = await loadTexture(_spritePath);
    _flashTemplate = await loadScene(
      'assets/resources/models/flashbang_west.glb',
    );
    _smokeTemplate = await loadScene('assets/resources/models/smoke_west.glb');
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
        final system = ParticleSystem(
          maxParticles: 48,
          shape: const SphereEmitterShape(radius: 2.2),
          spawner: Spawner(
            bursts: [ParticleBurst(time: 0, count: 30)],
            rate: 5,
          ),
          duration: 8,
          looping: false,
          lifetime: const UniformFloat(3.5, 4.5),
          startSize: const UniformFloat(2.2, 3.2),
          startSpeed: const UniformFloat(.02, .08),
          startRotation: const UniformFloat(0, math.pi * 2),
          gravity: vm.Vector3(0, .015, 0),
          modules: [
            SizeOverLifeModule(
              CurveFloat(ParticleCurve.linear(from: .6, to: 1.25)),
            ),
            ColorOverLifeModule(
              GradientColor(
                ColorGradient([
                  ColorStop(0, vm.Vector4(.48, .52, .49, 0)),
                  ColorStop(.12, vm.Vector4(.48, .52, .49, .9)),
                  ColorStop(.75, vm.Vector4(.48, .52, .49, .85)),
                  ColorStop(1, vm.Vector4(.48, .52, .49, 0)),
                ]),
              ),
            ),
          ],
        );
        final emitter = ParticleEmitterComponent(
          system: system,
          material: SpriteMaterial(colorTexture: _smokeTexture)
            ..blendMode = SpriteBlendMode.alpha
            ..cameraNearFade = .1,
        );
        final cloud = Node(name: 'smoke grenade cloud')
          ..position = grenade.body.position + vm.Vector3(0, 1.2, 0)
          ..addComponent(emitter);
        _scene.add(cloud);
        _smoke[grenade.id] = cloud;
        _emitters[grenade.id] = emitter;
      }
    }
  }

  void pause(bool paused) {
    for (final emitter in _emitters.values) {
      emitter.paused = paused;
    }
  }

  void dispose() {
    unawaited(releaseTexture(_spritePath));
  }
}
