import 'dart:math' as math;

import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import '../../../core/settings/game_settings.dart';
import 'arena_layout.dart';
import 'training_cubit.dart';
import 'weapon_state.dart';

class TrainingScene {
  TrainingScene(this.game);
  final TrainingCubit game;
  final scene = Scene();
  final _viewRig = Node(name: 'view rig');
  final _weaponRig = Node(name: 'weapon animation rig');
  final _targetNodes = <Node>[];
  final _targetMaterials = <PhysicallyBasedMaterial>[];
  final _guns = <WeaponType, Node>{};
  late Node _flash, _impact;
  bool _disposed = false;
  double _aim = 0;
  double _bob = 0;

  Future<void> load() async {
    await Scene.initializeStaticResources();
    if (_disposed) return;
    scene.environmentIntensity = 0.8;
    scene.exposure = 1;
    scene.directionalLight = DirectionalLight(
      direction: vm.Vector3(-0.4, -1, 0.6),
      intensity: 1.6,
      castsShadow: true,
      shadowCascadeCount: 2,
      shadowMapResolution: 1024,
      shadowMaxDistance: 35,
      shadowAmbientStrength: 0.2,
    );
    final concrete = _material(vm.Vector3(0.30, 0.34, 0.37), roughness: 0.92);
    final floor = _material(vm.Vector3(0.26, 0.29, 0.31), roughness: 0.93);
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
    try {
      final texture = await loadTexture(
        'assets/resources/textures/stone-color.jpg',
      );
      if (_disposed) return;
      floor.baseColorTexture = texture;
      floor.baseColorTextureTransform = TextureTransform(
        scale: vm.Vector2(10, 10),
      );
    } catch (error) {
      game.notice('Floor texture unavailable; using the base material.');
    }
    if (_disposed) return;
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
          box.kind == ArenaBoxKind.wall ? concrete : dark,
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
    for (final type in WeaponType.values) {
      final gun = await loadScene('assets/resources/models/${type.model}.glb');
      if (_disposed) return;
      gun.name = type.label;
      final bounds = gun.combinedLocalBounds;
      if (bounds != null) {
        final center = (bounds.min + bounds.max) * 0.5;
        final extent = bounds.max - bounds.min;
        final scale = (type == WeaponType.rifle ? 0.85 : 0.36) / extent.z;
        gun.scale = vm.Vector3.all(scale);
        gun.position = -center * scale;
      }
      gun.shadowCastingMode = ShadowCastingMode.off;
      final holder = Node(name: '${type.label} holder')..add(gun);
      holder.visible = type == game.weapon.type;
      _weaponRig.add(holder);
      _guns[type] = holder;
    }
    final glove = _material(vm.Vector3(0.07, 0.09, 0.10), roughness: 0.9);
    _weaponRig.add(
      _box(
        'right glove',
        vm.Vector3(0.025, -0.12, -0.06),
        vm.Vector3(0.09, 0.12, 0.14),
        glove,
      ),
    );
    _weaponRig.add(
      _box(
        'support glove',
        vm.Vector3(-0.03, -0.08, 0.18),
        vm.Vector3(0.10, 0.12, 0.18),
        glove,
      ),
    );
    _weaponRig.add(
      _box(
        'right sleeve',
        vm.Vector3(0.05, -0.19, -0.23),
        vm.Vector3(0.12, 0.15, 0.30),
        dark,
      ),
    );
    _weaponRig.add(
      _box(
        'left sleeve',
        vm.Vector3(-0.09, -0.20, 0.06),
        vm.Vector3(0.13, 0.14, 0.28),
        dark,
      ),
    );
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
    update(0, const GameSettings());
  }

  PerspectiveCamera camera(GameSettings settings) {
    final bob = game.player.grounded
        ? math.sin(_bob * 2) * 0.018 * (game.player.horizontalSpeed / 7)
        : 0.0;
    final eye = game.player.eye + vm.Vector3(0, bob, 0);
    return PerspectiveCamera(
      position: eye,
      target: eye + game.player.forward,
      fovRadiansY: (settings.fieldOfView - 18 * _aim) * math.pi / 180,
    );
  }

  void update(double dt, GameSettings settings) {
    _aim += (game.input.aiming ? 1 - _aim : -_aim) * (1 - math.exp(-15 * dt));
    _bob += game.player.horizontalSpeed * dt * 1.9;
    final playerCamera = camera(settings);
    _viewRig.lookAtFrom(playerCamera.position, playerCamera.target);
    final w = game.weapon;
    for (final entry in _guns.entries) {
      entry.value.visible = entry.key == w.type;
    }
    final reload = math.sin(w.reloadProgress * math.pi);
    final bob = game.player.grounded ? game.player.horizontalSpeed / 7 : 0.0;
    final swayX = math.sin(_bob) * 0.012 * bob,
        swayY = math.cos(_bob * 2) * 0.009 * bob;
    _weaponRig.position = vm.Vector3(
      0.23 * (1 - _aim) + swayX,
      -0.26 + 0.07 * _aim - reload * 0.28 - w.equip * 0.24 + swayY,
      0.64 - w.recoil * 0.075,
    );
    _weaponRig.rotation = vm.Quaternion.euler(
      -w.recoil * 0.055 + reload * 0.35,
      0,
      -reload * 0.6,
    );
    _flash.position = vm.Vector3(
      0,
      0,
      w.type == WeaponType.rifle ? 0.45 : 0.20,
    );
    _flash.visible = w.flash > 0;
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
  }
}
