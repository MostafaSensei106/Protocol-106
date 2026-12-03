import 'dart:math' as math;

import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import '../../../core/settings/game_settings.dart';
import 'arena_layout.dart';
import 'arena_materials.dart';
import 'training_cubit.dart';
import 'weapon_state.dart';
import 'weapon_effects.dart';
import 'viewmodel_arms.dart';

class TrainingScene {
  TrainingScene(this.game);
  final TrainingCubit game;
  final scene = Scene();
  final _materials = ArenaMaterials();
  final _lights = <SpotLight>[];
  GameSettings? _settings;
  final _viewRig = Node(name: 'view rig');
  final _weaponRig = Node(name: 'weapon animation rig');
  final _targetNodes = <Node>[];
  final _targetMaterials = <PhysicallyBasedMaterial>[];
  final _guns = <WeaponType, Node>{};
  final _pickupNodes = <int, Node>{};
  final _effects = WeaponEffects();
  final _arms = ViewmodelArms();
  int _lastShot = 0;
  double _pickTimer = 0;
  late Node _flash, _impact;
  bool _disposed = false;
  double _aim = 0;
  double _bob = 0;
  double _motionFov = 0;

  Future<void> load() async {
    await Scene.initializeStaticResources();
    if (_disposed) return;
    await _materials.load();
    if (_disposed) {
      _materials.dispose();
      _effects.dispose();
      return;
    }
    scene.environmentIntensity = 0.4;
    scene.directionalLight = null;
    scene.postProcess.bloom
      ..threshold = 1.6
      ..intensity = 0.10
      ..scatter = 0.5;
    scene.postProcess.colorGrading
      ..enabled = true
      ..contrast = 1.04
      ..saturation = 0.93;
    scene.ambientOcclusion.intensity = 0.65;
    for (final setup in [
      (vm.Vector3(-5, 6.6, -5), vm.Vector3(1, 0.86, 0.72), 72.0),
      (vm.Vector3(5, 6.6, 5), vm.Vector3(0.73, 0.88, 1), 65.0),
      (vm.Vector3(-5, 6.6, 6), vm.Vector3(1, 0.88, 0.76), 45.0),
      (vm.Vector3(5, 6.6, -6), vm.Vector3(0.73, 0.88, 1), 45.0),
    ]) {
      final light = SpotLight(
        color: setup.$2,
        intensity: setup.$3,
        range: 20,
        innerConeAngle: 0.6,
        outerConeAngle: 1.15,
        radius: 0.3,
        shadowMapResolution: 1024,
        shadowNormalBias: 0.025,
        shadowDepthBias: 0.002,
        shadowSoftness: 1.8,
      );
      final node = Node(name: 'overhead luminaire ${_lights.length}')
        ..position = setup.$1
        ..addComponent(SpotLightComponent(light));
      _lights.add(light);
      scene.add(node);
    }
    final concrete = _materials.wall;
    final floor = _materials.floor;
    final dark = _material(
      vm.Vector3(0.045, 0.065, 0.075),
      metallic: 0.35,
      roughness: 0.65,
    );
    final orange = _material(
      vm.Vector3(0.92, 0.23, 0.065),
      metallic: 0.1,
      roughness: 0.48,
    );
    final teal = _material(
      vm.Vector3(0.10, 0.57, 0.51),
      metallic: 0.35,
      roughness: 0.42,
    );
    final light = _material(
      vm.Vector3(0.8, 0.85, 0.82),
      emission: vm.Vector3(2.5, 2.8, 2.6),
    );
    scene.add(
      _box('floor', vm.Vector3(0, -0.15, 0), vm.Vector3(24, 0.3, 24), floor),
    );
    scene.add(
      _box(
        'ceiling',
        vm.Vector3(0, 7.15, 0),
        vm.Vector3(24.8, 0.3, 24.8),
        dark,
      ),
    );
    for (var i = 0; i < game.arena.boxes.length; i++) {
      final box = game.arena.boxes[i];
      scene.add(
        _box(
          'arena block $i',
          box.center,
          box.size,
          box.kind == ArenaBoxKind.wall
              ? concrete
              : (i.isEven ? _materials.metal : _materials.wood),
        ),
      );
      if (box.kind != ArenaBoxKind.wall) {
        scene.add(
          _box(
            'cover top $i',
            box.center + vm.Vector3(0, box.size.y / 2 + 0.025, 0),
            vm.Vector3(box.size.x + 0.03, 0.05, box.size.z + 0.03),
            box.kind == ArenaBoxKind.platform ? teal : orange,
          ),
        );
      }
    }
    for (var i = -2; i <= 2; i++) {
      final x = i * 4.0;
      scene.add(
        _box(
          'rear wall rib $i',
          vm.Vector3(x, 3.5, 11.94),
          vm.Vector3(0.08, 6.8, 0.12),
          dark,
        ),
      );
      scene.add(
        _box(
          'rear orange band $i',
          vm.Vector3(x, 4.9, 11.83),
          vm.Vector3(3.85, 0.16, 0.05),
          orange,
        ),
      );
      scene.add(
        _box(
          'ceiling light $i',
          vm.Vector3(x, 6.91, 0),
          vm.Vector3(0.12, 0.05, 20),
          light,
        ),
      );
    }
    for (final x in [-2.5, 2.5]) {
      scene.add(
        _box(
          'lane marking $x',
          vm.Vector3(x, 0.007, 0),
          vm.Vector3(0.035, 0.014, 21),
          teal,
        ),
      );
    }
    for (var i = 0; i < game.targets.length; i++) {
      final target = game.targets[i];
      final root = Node(name: 'target ${i + 1}');
      final material = _material(
        vm.Vector3(0.93, 0.26, 0.09),
        metallic: 0.2,
        roughness: 0.38,
      );
      root.add(
        Node(
          name: 'target sphere',
          mesh: Mesh(SphereGeometry(radius: 0.42), material),
        ),
      );
      root.add(
        _box(
          'target spine',
          vm.Vector3(0, -target.origin.y / 2 - 0.21, 0.12),
          vm.Vector3(0.055, target.origin.y - 0.42, 0.055),
          dark,
        ),
      );
      root.add(
        _box(
          'target foot',
          vm.Vector3(0, -target.origin.y + 0.05, 0.12),
          vm.Vector3(0.65, 0.1, 0.65),
          dark,
        ),
      );
      root.add(
        _box(
          'target marker',
          vm.Vector3(0, 0, -0.413),
          vm.Vector3(0.18, 0.18, 0.015),
          light,
        ),
      );
      scene.add(root);
      _targetNodes.add(root);
      _targetMaterials.add(material);
    }
    scene.add(_viewRig);
    _viewRig.add(_weaponRig);
    for (final type in WeaponType.values.where(
      (type) => type != WeaponType.unarmed,
    )) {
      final gun = await loadScene('assets/resources/models/${type.model}.glb');
      if (_disposed) return;
      gun.name = type.label;
      final bounds = gun.combinedLocalBounds;
      if (bounds != null) {
        final center = (bounds.min + bounds.max) * 0.5;
        final extent = bounds.max - bounds.min;
        final scale = type.length / extent.z;
        gun.scale = vm.Vector3.all(scale);
        gun.position = -center * scale;
      }
      gun.shadowCastingMode = ShadowCastingMode.off;
      final holder = Node(name: '${type.label} holder')..add(gun);
      holder.visible = type == game.weapon.type;
      _weaponRig.add(holder);
      _guns[type] = holder;
    }
    await _arms.load(_weaponRig);
    if (_disposed) return;
    _flash =
        Node(
            name: 'muzzle flash',
            mesh: Mesh(
              SphereGeometry(radius: 0.055),
              _material(
                vm.Vector3(1, 0.7, 0.15),
                emission: vm.Vector3(7, 3, 0.4),
              ),
            ),
          )
          ..scale = vm.Vector3(1, 1, 2.5)
          ..visible = false;
    _weaponRig.add(_flash);
    _impact = Node(
      name: 'hit spark',
      mesh: Mesh(
        SphereGeometry(radius: 0.035),
        _material(vm.Vector3(0.9, 0.8, 0.3), emission: vm.Vector3(3, 1.8, 0.2)),
      ),
    )..visible = false;
    scene.add(_impact);
    await _effects.load(scene, _weaponRig);
    if (_disposed) {
      _effects.dispose();
      return;
    }
    _syncPickups();
    applySettings(const GameSettings());
    update(0, const GameSettings());
  }

  PerspectiveCamera camera(GameSettings settings) {
    final bob = game.player.grounded && !game.player.sliding
        ? math.sin(_bob * 2) *
              0.018 *
              settings.weaponSway *
              (game.player.horizontalSpeed / 7)
        : 0.0;
    final motion = settings.weaponSway;
    final landing = game.landingImpulse * 0.065 * motion;
    final eye = game.player.eye + vm.Vector3(0, bob - landing, 0);
    final lean =
        -game.player.velocity.dot(game.player.right) / 7 * 0.022 * motion;
    final up =
        vm.Vector3(0, 1, 0) * math.cos(lean) +
        game.player.right * math.sin(lean);
    final recoil = game.weapon.recoil * 0.009 * motion;
    final direction = (game.player.forward + vm.Vector3(0, recoil, 0))
        .normalized();
    return PerspectiveCamera(
      position: eye,
      target: eye + direction,
      up: up,
      fovRadiansY:
          (settings.fieldOfView +
              _motionFov -
              (game.weapon.type == WeaponType.sniper ? 40 : 18) * _aim) *
          math.pi /
          180,
    );
  }

  void applySettings(GameSettings settings) {
    if (settings == _settings) return;
    _settings = settings;
    scene.renderScale = settings.renderScale;
    scene.renderQuality
      ..tier = switch (settings.graphicsPreset) {
        GraphicsPreset.low => RenderQualityTier.low,
        GraphicsPreset.balanced => RenderQualityTier.medium,
        GraphicsPreset.high => RenderQualityTier.high,
      }
      ..adaptive = settings.adaptiveQuality
      ..targetFrameRate = settings.frameRateLimit.toDouble()
      ..minRenderScale = 0.65;
    scene.antiAliasingMode = switch (settings.smoothing) {
      EdgeSmoothing.off => AntiAliasingMode.none,
      EdgeSmoothing.fxaa => AntiAliasingMode.fxaa,
      EdgeSmoothing.smaa => AntiAliasingMode.smaa,
      EdgeSmoothing.msaa => AntiAliasingMode.msaa,
    };
    scene.exposure = settings.exposure;
    scene.ambientOcclusion.enabled = settings.ambientOcclusion;
    scene.postProcess.bloom.enabled = settings.bloom;
    for (var i = 0; i < _lights.length; i++) {
      _lights[i].castsShadow = settings.shadows && i < 2;
    }
  }

  void update(double dt, GameSettings settings) {
    applySettings(settings);
    final speedFov = game.player.sliding
        ? 6.0
        : game.input.sprint && game.player.horizontalSpeed > 5
        ? 3.0
        : 0.0;
    _motionFov += (speedFov - _motionFov) * (1 - math.exp(-7 * dt));
    _aim += (game.input.aiming ? 1 - _aim : -_aim) * (1 - math.exp(-15 * dt));
    _bob += game.player.horizontalSpeed * dt * 1.9;
    final playerCamera = camera(settings);
    _viewRig.lookAtFrom(
      playerCamera.position,
      playerCamera.target,
      up: playerCamera.up,
    );
    final w = game.weapon;
    _weaponRig.visible = w.type != WeaponType.unarmed;
    _syncPickups();
    _pickTimer += dt;
    if (_pickTimer > 0.08) {
      _pickTimer = 0;
      pickInteraction();
    }
    for (final entry in _guns.entries) {
      entry.value.visible = entry.key == w.type;
    }
    final reload = math.sin(w.reloadProgress * math.pi);
    final bob = game.player.grounded && !game.player.sliding
        ? game.player.horizontalSpeed / 7
        : 0.0;
    final swayX = math.sin(_bob) * 0.012 * bob * settings.weaponSway,
        swayY = math.cos(_bob * 2) * 0.009 * bob * settings.weaponSway;
    _weaponRig.position = vm.Vector3(
      0.23 * (1 - _aim) + swayX,
      -0.26 + 0.14 * _aim - reload * 0.28 - w.equip * 0.24 + swayY,
      0.64 - w.recoil * 0.075,
    );
    _weaponRig.rotation = vm.Quaternion.euler(
      -w.recoil * 0.055 + reload * 0.35,
      0,
      -reload * 0.6,
    );
    _arms.update(w.type, w.reloadProgress, w.reloading);
    _flash.position = vm.Vector3(0, 0, w.type.length / 2 + 0.025);
    _flash.visible = false;
    if (game.shots > _lastShot) {
      _lastShot = game.shots;
      final local = vm.Vector3(0, 0, w.type.length / 2 + 0.025);
      final world = _weaponRig.globalTransform.transform3(local.clone());
      _effects.fire(local, world, game.impact);
    }
    _lastShot = game.shots;
    _impact.visible = game.impactTime > 0 && game.impact != null;
    if (game.impact != null) {
      _impact.position = game.impact! - game.player.forward * 0.04;
    }
    for (var i = 0; i < _targetNodes.length; i++) {
      final target = game.targets[i];
      _targetNodes[i].position = target.position;
      _targetNodes[i].visible = target.active;
      _targetMaterials[i].emissiveFactor = target.flash > 0
          ? vm.Vector4(2, 0.7, 0.1, 1)
          : vm.Vector4.zero();
    }
  }

  void pickInteraction() {
    final hit = scene.raycast(
      vm.Ray.originDirection(game.player.eye, game.player.forward),
      maxDistance: 2.2,
      where: (node) {
        for (Node? parent = node; parent != null; parent = parent.parent) {
          if (identical(parent, _viewRig)) return false;
        }
        return !node.name.contains('spark') &&
            !node.name.contains('vapor') &&
            !node.name.contains('flame');
      },
    );
    game.preferredPickupId = null;
    for (Node? node = hit?.node; node != null; node = node.parent) {
      for (final entry in _pickupNodes.entries) {
        if (identical(entry.value, node)) {
          game.preferredPickupId = entry.key;
          return;
        }
      }
    }
  }

  void _syncPickups() {
    final ids = game.pickups.map((pickup) => pickup.id).toSet();
    for (final id
        in _pickupNodes.keys.where((id) => !ids.contains(id)).toList()) {
      scene.root.remove(_pickupNodes.remove(id)!);
    }
    for (final pickup in game.pickups) {
      if (_pickupNodes.containsKey(pickup.id)) continue;
      final template = _guns[pickup.type]?.children.first;
      if (template == null) continue;
      final node = Node(name: 'pickup ${pickup.type.label}')
        ..position = pickup.position
        ..rotation = vm.Quaternion.axisAngle(vm.Vector3(0, 1, 0), math.pi / 2)
        ..add(template.clone());
      scene.add(node);
      _pickupNodes[pickup.id] = node;
    }
  }

  void setPaused(bool paused) => _effects.pause(paused);

  PhysicallyBasedMaterial _material(
    vm.Vector3 color, {
    double metallic = 0,
    double roughness = 0.7,
    vm.Vector3? emission,
  }) => PhysicallyBasedMaterial()
    ..baseColorFactor = vm.Vector4(color.x, color.y, color.z, 1)
    ..metallicFactor = metallic
    ..roughnessFactor = roughness
    ..emissiveFactor = emission == null
        ? vm.Vector4.zero()
        : vm.Vector4(emission.x, emission.y, emission.z, 1);
  Node _box(
    String name,
    vm.Vector3 center,
    vm.Vector3 size,
    Material material,
  ) =>
      Node(name: name, mesh: Mesh(CuboidGeometry(size), material))
        ..position = center;
  void dispose() {
    _disposed = true;
    scene.dispose();
    _materials.dispose();
    _effects.dispose();
  }
}
