import 'dart:math' as math;
import 'dart:async';

import 'package:flutter_scene/scene.dart';
import 'package:flutter_scene/physics.dart';
import 'package:vector_math/vector_math.dart' as vm;

import '../../../core/audio/game_audio.dart';
import '../../../core/settings/game_settings.dart';
import '../../../core/physics/scene_body_component.dart';
import '../../../core/levels/level_lod.dart';
import '../../../core/rendering/scene_atmosphere.dart';
import '../../../core/rendering/scene_quality.dart';
import '../../../core/rendering/game_scene_space.dart';
import '../../../core/rendering/scene_sky.dart';
import '../../../core/rendering/night_lamps.dart';
import '../../../core/rendering/level_surfaces.dart';
import '../../../core/rendering/surface_box.dart';
import '../../../core/rendering/view_visibility.dart';
import '../../../core/rendering/visible_instance.dart';
import 'detailed_weapon_rig.dart';
import 'universal_arms_rig.dart';
import '../../../core/animation/pose_composer.dart';
import 'arena_layout.dart';
import 'arena_materials.dart';
import 'training_cubit.dart';
import 'weapon_state.dart';
import 'weapon_effects.dart';
import 'combat_effects.dart';
import 'range_environment.dart';
import 'fft_ocean_surface.dart';
import 'reload_motion.dart';

class TrainingScene {
  TrainingScene(this.game) {
    GameSceneSpace.configure(scene);
  }
  final TrainingCubit game;
  final scene = Scene();

  /// Diagnostics can freeze sky uniforms and its environment refresh together.
  bool skyUpdatesEnabled = true;
  int surfaceBindingCount = 0;
  final _materials = ArenaMaterials();
  final physics = PhysicsWorld(BasicSimulation());
  final _vegetation = <VisibleInstance>[];
  ({int hidden, int visible}) visibilityStats = (hidden: 0, visible: 0);
  GameSettings? _settings;
  SceneSky? _sky;
  FftOceanSurface? _water;
  int get waterUpdateMicros => _water?.lastUpdateMicros ?? 0;
  int get waterPeakUpdateMicros => _water?.peakUpdateMicros ?? 0;
  final _nightLamps = NightLamps();
  final _viewRig = Node(name: 'view rig');
  final _weaponRig = Node(name: 'weapon animation rig');
  final _targetNodes = <Node>[];
  final _targetMaterials = <PhysicallyBasedMaterial>[];
  final _guns = <WeaponType, Node>{};
  final _rigs = <WeaponType, DetailedWeaponRig>{};
  UniversalArmsRig? _arms;
  int get armsMeshCount {
    var count = 0;
    void visit(Node node) {
      if (node.name == 'FPArms') count++;
      for (final child in node.children) {
        visit(child);
      }
    }

    for (final rig in _rigs.values) {
      visit(rig.model);
    }
    return count;
  }

  int get armsJointCount => _arms?.jointCount ?? 0;
  String? get armsWeapon => _arms?.activeWeapon;
  vm.Vector3? get leftWristPosition =>
      _arms?.leftWrist.globalTransform.getTranslation();
  double _breathingTime = 0;
  final _pickupNodes = <int, Node>{};
  final _effects = WeaponEffects();
  final _combat = CombatEffects();
  double _lastYaw = 0,
      _lastPitch = 0,
      _lookSwayX = 0,
      _lookSwayY = 0,
      _lookRoll = 0;
  int _lastShot = 0, _shellCursor = 0;
  double _pickTimer = 0;
  late Node _flash, _impact;
  late PointLight _muzzleLight;
  vm.Vector3 _lastMuzzleLocal = vm.Vector3(0, .04, .5);
  bool _disposed = false;
  double _aim = 0;
  double get aimProgress => _aim;
  double _bob = 0, _bobWeight = 0;
  double _sprintPose = 0,
      _slidePose = 0,
      _wallLowering = 0,
      _strafeTilt = 0,
      _traversalPose = 0;

  Future<void> load() async {
    await Scene.initializeStaticResources();
    if (_disposed) return;
    await _materials.load();
    if (_disposed) {
      _materials.dispose();
      _effects.dispose();
      _combat.dispose();
      return;
    }
    final source = await loadFmatSky('assets/shaders/weather_sky.fmat');
    if (_disposed) return;
    final sky = _sky = SceneSky(source)..update(0, const GameSettings());
    scene.skybox = Skybox(source);
    scene.skyEnvironment = SkyEnvironment(
      source,
      refresh: SkyEnvironmentRefresh.interval,
      interval: const Duration(seconds: 5),
      faceResolution: 64,
      equirectWidth: 256,
    );
    scene.sunLight = SunLight(
      sky,
      shadowSoftness: .16,
      shadowAmbientStrength: .25,
    );
    scene.root.addComponent(physics);
    scene.add(
      Node(name: 'player physics body')..addComponent(
        SceneBodyComponent(
          game.player.body,
          height: () => game.player.bodyHeight,
        ),
      ),
    );
    scene.toneMapping = ToneMappingMode.aces;
    scene.postProcess.bloom
      ..threshold = 1.6
      ..intensity = 0.10
      ..scatter = 0.5;
    scene.postProcess.colorGrading
      ..enabled = true
      ..contrast = 1.04
      ..saturation = 0.93;
    scene.ambientOcclusion.intensity = 0.65;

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

    if (game.level case final level?) {
      final world = GameSceneSpace.imported(await loadScene(level.sceneAsset));
      if (_disposed) return;
      surfaceBindingCount = bindLevelSurfaces(world, _materials.surfaces);
      bindLevelLods(world, level.metadata.lodGroups);
      scene.add(world);
      for (final box in game.arena.boxes) {
        scene.add(
          Node(name: 'level collider')
            ..position = box.center
            ..addComponent(
              Collider(
                shape: BoxShape(halfExtents: box.size * .5),
                collisionLayer: 1,
              ),
            ),
        );
      }
      for (final light in level.lights) {
        scene.add(
          Node(name: light.id)
            ..position = light.position
            ..addComponent(
              PointLightComponent(
                PointLight(color: light.color, intensity: light.intensity),
              ),
            ),
        );
      }
    } else {
      _water = buildRangeEnvironment(scene, game.arena, _materials);
      for (var i = 0; i < game.arena.boxes.length; i++) {
        final box = game.arena.boxes[i];
        scene.add(
          _box('arena block $i', box.center, box.size, switch (box.kind) {
            ArenaBoxKind.platform => _materials.wood,
            ArenaBoxKind.rangeWall ||
            ArenaBoxKind.rangeRoof => _materials.metal,
            ArenaBoxKind.rangeFrame => dark,
            ArenaBoxKind.rangeBalcony => _materials.wood,
            ArenaBoxKind.container => _materials.metal,
            ArenaBoxKind.cover => _materials.metal,
            _ => _materials.wood,
          }),
        );
        if (box.kind == ArenaBoxKind.rack) {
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
      await _loadGroundCover();
    }
    if (_disposed) return;
    final lampX = game.level == null ? 6.0 : 8.0;
    for (final x in [-lampX, lampX]) {
      for (final z in game.level == null ? [-5.0, 9.0] : [-7.5, 7.5]) {
        final ground = game.arena.terrain.height(x, z);
        final foot = vm.Vector3(x, ground, z);
        _nightLamps.add(scene, foot);
        final pole = ArenaBox(
          foot + vm.Vector3(0, 1.9, 0),
          vm.Vector3(.16, 3.8, .16),
        );
        game.arena.boxes.add(pole);
        scene.add(
          Node(name: 'lamp collider')
            ..position = pole.center
            ..addComponent(
              Collider(
                shape: BoxShape(halfExtents: pole.size * .5),
                collisionLayer: 1,
              ),
            ),
        );
      }
    }
    for (var i = 0; i < game.targets.length; i++) {
      final root = Node(name: 'target ${i + 1}');
      final material = _material(
        vm.Vector3(.018, .022, .025),
        metallic: .45,
        roughness: .72,
      );
      root.add(
        buildRangeTarget(
          material,
          dark,
          _material(vm.Vector3(.84, .84, .75), roughness: .85),
          circular: game.targets[i].circular,
        ),
      );
      scene.add(root);
      _targetNodes.add(root);
      _targetMaterials.add(material);
    }
    scene.add(_viewRig);
    _viewRig.add(_weaponRig);
    final profiles = await DetailedWeaponRig.profiles();
    for (final type in WeaponType.values.where(
      (type) => type != WeaponType.unarmed,
    )) {
      final gun = GameSceneSpace.imported(
        await loadScene('assets/resources/models/${type.model}.glb'),
      );
      if (_disposed) return;
      final id = type.model.substring(3);
      _rigs[type] = DetailedWeaponRig(gun, id, profiles[id]!);
      gun.name = type.label;
      final holder = Node(name: '${type.label} holder')
        ..add(_rigs[type]!.frame);
      holder.visible = type == game.weapon.type;
      _weaponRig.add(holder);
      _guns[type] = holder;
    }
    final clips = await loadScene('assets/animations/fps_reload.glb');
    if (_disposed) return;
    for (final rig in _rigs.values) {
      rig.setSkeletalAnimations(clips.parsedAnimations);
    }
    _arms = UniversalArmsRig(_rigs.values.toList());
    final flashMaterial = _material(
      vm.Vector3(1.0, 0.85, 0.35),
      roughness: 0.2,
      emission: vm.Vector3(9.5, 4.5, 1.0),
    );
    _muzzleLight = PointLight(
      color: vm.Vector3(1.0, 0.72, 0.30),
      intensity: 0,
      range: 7.5,
    );
    _flash = Node(name: 'muzzle flash')
      ..addComponent(PointLightComponent(_muzzleLight))
      ..add(
        Node(
            name: 'muzzle core',
            mesh: Mesh(SphereGeometry(radius: 0.022), flashMaterial),
          )
          ..scale = vm.Vector3(1, 1, 2.4)
          ..shadowCastingMode = ShadowCastingMode.off
          ..raycastable = false,
      )
      ..add(
        Node(
            name: 'muzzle fin h',
            mesh: Mesh(
              CuboidGeometry(vm.Vector3(0.11, 0.005, 0.08)),
              flashMaterial,
            ),
          )
          ..shadowCastingMode = ShadowCastingMode.off
          ..raycastable = false,
      )
      ..add(
        Node(
            name: 'muzzle fin v',
            mesh: Mesh(
              CuboidGeometry(vm.Vector3(0.005, 0.11, 0.08)),
              flashMaterial,
            ),
          )
          ..shadowCastingMode = ShadowCastingMode.off
          ..raycastable = false,
      )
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
    await _combat.load(scene);
    if (_disposed) {
      _effects.dispose();
      _combat.dispose();
      return;
    }
    _syncPickups();
    applySettings(const GameSettings());
    update(0, const GameSettings());
  }

  PerspectiveCamera camera(GameSettings settings) {
    final alpha = game.renderAlpha;
    final direction = game.renderAimForward(smooth: settings.smoothLook);
    final right = vm.Vector3(0, 1, 0).cross(direction).normalized();
    final up = direction.cross(right).normalized();
    final swayScale = settings.weaponSway * (1 - _aim * 0.75) * _bobWeight;
    final bobVertical = math.cos(_bob * 2) * 0.015 * swayScale;
    final bobHorizontal = math.sin(_bob) * 0.009 * swayScale;
    final eye =
        game.renderEye +
        right * bobHorizontal +
        vm.Vector3(0, bobVertical - game.landingImpulse * 0.07, 0);
    final rollAngle =
        game.feedback.roll.at(alpha) + _strafeTilt + _slidePose * 0.045;
    final rolledUp = vm.Quaternion.axisAngle(direction, rollAngle).rotated(up);
    final fovDeg =
        (settings.fieldOfView +
                3.5 * _sprintPose +
                5.0 * _slidePose -
                (game.weapon.type == WeaponType.sniper ? 40.0 : 18.0) * _aim -
                game.feedback.fovKick.at(alpha))
            .clamp(30.0, 115.0);
    return GameSceneSpace.camera(
      eye: eye,
      direction: direction,
      up: rolledUp,
      fovRadiansY: fovDeg * math.pi / 180,
    );
  }

  void applySettings(GameSettings settings) {
    if (settings == _settings) return;
    if (_settings?.skyPreset != settings.skyPreset ||
        _settings?.timeOfDay != settings.timeOfDay) {
      _sky?.update(0, settings);
      scene.skyEnvironment?.invalidate();
      scene.invalidateGlobalIllumination();
    }
    _settings = settings;
    applySceneQuality(scene, settings);
    applySceneAtmosphere(scene, settings);
  }

  void update(double dt, GameSettings settings, {double aspectRatio = 16 / 9}) {
    applySettings(settings);
    final safeDt = dt.clamp(0.0, 0.05);
    _water?.update(safeDt);
    if (skyUpdatesEnabled) _sky?.update(safeDt, settings);
    _nightLamps.update(
      _sky?.clock.nightLightGain ?? 0,
      shadows:
          settings.shadows && settings.graphicsPreset == GraphicsPreset.high,
    );
    final alpha = game.renderAlpha;
    game.player.mouse.stepVisual(safeDt, smooth: settings.smoothLook);
    _aim +=
        (game.input.aiming && !game.player.traversing ? 1 - _aim : -_aim) *
        (1 - math.exp(-15 * safeDt));
    final speedNorm = game.player.grounded && !game.player.sliding
        ? (game.player.horizontalSpeed / 7).clamp(0.0, 1.0)
        : 0.0;
    _bobWeight += (speedNorm - _bobWeight) * (1 - math.exp(-10 * safeDt));
    _bob += game.player.horizontalSpeed * safeDt * 1.9;
    final playerCamera = camera(settings);
    _viewRig.localTransform = GameSceneSpace.viewmodelTransform(playerCamera);
    final viewFov = (60 - 6 * _aim) * math.pi / 180;
    final projectionScale =
        math.tan(playerCamera.fovRadiansY / 2) / math.tan(viewFov / 2);
    _viewRig.scale = vm.Vector3(projectionScale, projectionScale, 1);
    final w = game.weapon;
    _weaponRig.visible = w.type != WeaponType.unarmed;
    _syncPickups();
    final visibility = ViewVisibility(
      eye: playerCamera.position,
      forward: (playerCamera.target - playerCamera.position).normalized(),
      up: playerCamera.up,
      verticalFov: playerCamera.fovRadiansY,
      aspect: aspectRatio,
    );
    final low = settings.graphicsPreset == GraphicsPreset.low;
    final high = settings.graphicsPreset == GraphicsPreset.high;
    var hidden = 0, visible = 0;
    for (final instance in _vegetation) {
      if (!visibility.containsSphere(
        instance.center,
        instance.radius,
        distance: low
            ? 14
            : high
            ? 28
            : 22,
      )) {
        instance.setLevel(-1);
        hidden++;
      } else {
        instance.setLevel(0);
        visible++;
      }
    }
    visibilityStats = (hidden: hidden, visible: visible);
    _pickTimer += dt;
    if (_pickTimer > 0.08) {
      _pickTimer = 0;
      if (game.nearbyPickup != null) {
        pickInteraction();
      } else {
        game.preferredPickupId = null;
      }
    }
    for (final entry in _guns.entries) {
      entry.value.visible = entry.key == w.type;
    }
    final reload = w.reloading
        ? ReloadMotion.sample(w.reloadProgress, w.type)
        : const ReloadMotion(0, 0, 0);
    final dyaw = game.player.yaw - _lastYaw;
    final dpitch = game.player.pitch - _lastPitch;
    _lastYaw = game.player.yaw;
    _lastPitch = game.player.pitch;
    final yawRate = safeDt > 1e-4 ? (dyaw / safeDt).clamp(-6.0, 6.0) : 0.0;
    final pitchRate = safeDt > 1e-4 ? (dpitch / safeDt).clamp(-6.0, 6.0) : 0.0;
    final returnRate = 1 - math.exp(-14 * safeDt);
    _lookSwayX += (-yawRate * .0055 - _lookSwayX) * returnRate;
    _lookSwayY += (pitchRate * .0045 - _lookSwayY) * returnRate;
    _lookRoll += (-yawRate * .011 - _lookRoll) * returnRate;
    final rig = _rigs[w.type];
    final sprint = game.player.sprinting && game.player.grounded
        ? (game.player.horizontalSpeed / 7).clamp(0.0, 1.0) * (1 - _aim)
        : 0.0;
    final slideTarget = game.player.sliding ? 1.0 : 0.0;
    final strafeTarget =
        -game.input.strafe * 0.015 * settings.weaponSway * (1 - _aim * 0.6);
    final obstruction = game.arena.boxes
        .map(
          (box) =>
              box.rayDistance(game.player.eye, game.player.forward, limit: 1.1),
        )
        .whereType<double>()
        .fold<double>(1.1, math.min);
    final wallLowering = ((1.1 - obstruction) / 0.7).clamp(0.0, 1.0);
    final poseBlend = 1 - math.exp(-12 * safeDt);
    _sprintPose += (sprint - _sprintPose) * poseBlend;
    _slidePose += (slideTarget - _slidePose) * poseBlend;
    _traversalPose +=
        ((game.player.traversing ? 1 : 0) - _traversalPose) * poseBlend;
    _strafeTilt += (strafeTarget - _strafeTilt) * poseBlend;
    _wallLowering += (wallLowering - _wallLowering) * poseBlend;
    final swayX = math.sin(_bob) * 0.012 * _bobWeight * settings.weaponSway,
        swayY = math.cos(_bob * 2) * 0.009 * _bobWeight * settings.weaponSway;
    final hip = rig?.hipPosition ?? vm.Vector3.zero();
    final aim = rig?.aimPosition ?? vm.Vector3.zero();
    final fb = game.feedback;
    _breathingTime += safeDt;
    final motionScale = settings.weaponSway;
    final breathing = breathingOffset(
      _breathingTime,
      motionScale: motionScale,
      ads: _aim,
      movementWeight: _bobWeight,
      amplitude: rig?.animationProfile.breathingAmplitude ?? 0,
    );
    final pose = composeViewmodelPose(
      hip: hip,
      aim: aim,
      hipRotation: rig?.hipRotation ?? vm.Quaternion.identity(),
      ads: _aim,
      layers: [
        PoseLayer(
          PoseLayerKind.locomotion,
          offset: vm.Vector3(0, -_sprintPose * .04, 0),
          rotation: vm.Quaternion.euler(
            _sprintPose * .25,
            0,
            -_sprintPose * .18,
          ),
        ),
        PoseLayer(
          PoseLayerKind.procedural,
          offset:
              breathing +
              vm.Vector3(
                swayX * (1 - _aim * .8) +
                    _lookSwayX * (1 - _aim * .85) * motionScale,
                swayY * (1 - _aim * .8) +
                    _lookSwayY * (1 - _aim * .7) * motionScale,
                0,
              ),
          rotation: vm.Quaternion.euler(
            0,
            _lookSwayX * .65 * motionScale,
            _lookRoll * (1 - _aim * .7) * motionScale,
          ),
        ),
        PoseLayer(
          PoseLayerKind.reload,
          offset: vm.Vector3(0, -reload.lower, 0),
          rotation: vm.Quaternion.euler(reload.tilt, 0, reload.roll),
        ),
        PoseLayer(
          PoseLayerKind.feedback,
          offset: vm.Vector3(
            fb.weaponJoltX.at(alpha) * .018,
            fb.weaponRise.at(alpha) * .022,
            -fb.kick.at(alpha),
          ),
          rotation: vm.Quaternion.euler(
            -fb.weaponPitch.at(alpha) - fb.pitch.at(alpha) * .35,
            fb.weaponYaw.at(alpha),
            fb.weaponRoll.at(alpha) + fb.roll.at(alpha) * .4,
          ),
        ),
        PoseLayer(
          PoseLayerKind.equip,
          offset: vm.Vector3(0, 0, -w.equip * .18),
          rotation: vm.Quaternion.euler(w.equip * .35, 0, 0),
        ),
        PoseLayer(
          PoseLayerKind.traversal,
          offset: vm.Vector3(0, -_traversalPose * .2, 0),
          rotation: vm.Quaternion.euler(_traversalPose * .4, 0, 0),
        ),
        PoseLayer(
          PoseLayerKind.obstruction,
          offset: vm.Vector3(0, -_wallLowering * .07, -_wallLowering * .10),
        ),
      ],
    );
    _weaponRig
      ..position = pose.position
      ..rotation = pose.rotation;
    rig?.update(w);
    assert(
      rig == null ||
          rig.muzzle == null ||
          rig.grip == null ||
          (rig.muzzle! - rig.grip!).dot(
                GameSceneSpace.reflect(game.player.forward),
              ) >
              0,
      'The weapon muzzle must face away from the player.',
    );
    final worldMuzzle =
        rig?.muzzle ??
        _weaponRig.globalTransform.transform3(
          vm.Vector3(0, .04, w.type.length * .7),
        );
    _lastMuzzleLocal = vm.Matrix4.inverted(_weaponRig.globalTransform)
        .transform3(worldMuzzle.clone());
    if (w.flash > 0 && w.type != WeaponType.unarmed) {
      final flashLife = (w.flash / 0.055).clamp(0.0, 1.0);
      final weaponFlashScale = switch (w.type) {
        WeaponType.shotgun || WeaponType.sniper => 1.35,
        WeaponType.pistol || WeaponType.smg => 0.8,
        _ => 1.0,
      };
      _flash
        ..visible = true
        ..position = _lastMuzzleLocal
        ..rotation = vm.Quaternion.euler(0, 0, game.shots * 1.15)
        ..scale = vm.Vector3.all((0.55 + 0.55 * flashLife) * weaponFlashScale);
      _muzzleLight.intensity = flashLife * 6.5;
    } else {
      _flash.visible = false;
      _muzzleLight.intensity = 0;
    }
    if (game.shots > _lastShot) {
      _lastShot = game.shots;
      _effects.fire(
        _lastMuzzleLocal,
        GameSceneSpace.reflect(worldMuzzle),
        game.aimForward,
        w.type,
        game.impact,
      );
      _combat.eject(
        GameSceneSpace.reflect(
          rig?.ejection ??
              (worldMuzzle - GameSceneSpace.reflect(game.aimForward) * .22),
        ),
        game.player.right,
        game.aimForward,
        w.type,
        game.shots,
      );
    }
    _lastShot = game.shots;
    _combat.update(
      safeDt,
      game.grenades,
      game.arena,
      onCasingBounce: (type) {
        final idx = _shellCursor++ % 3;
        final cue = type == WeaponType.shotgun
            ? switch (idx) {
                0 => SoundCue.shotgunShellDrop1,
                1 => SoundCue.shotgunShellDrop2,
                _ => SoundCue.shotgunShellDrop3,
              }
            : switch (idx) {
                0 => SoundCue.shellDrop1,
                1 => SoundCue.shellDrop2,
                _ => SoundCue.shellDrop3,
              };
        game.onSound?.call(cue);
      },
    );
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
      GameSceneSpace.ray(game.player.eye, game.player.forward),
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
      final gunOnly = template.clone();
      void removeArms(Node node) {
        for (final child in node.children.toList()) {
          if (child.name == 'FPRig' || child.name == 'FPArms') {
            node.remove(child);
          } else {
            removeArms(child);
          }
        }
      }

      removeArms(gunOnly);
      for (final meshNode in gunOnly.meshNodes) {
        meshNode.raycastable = true;
      }
      final node = Node(name: 'pickup ${pickup.type.label}')
        ..position = pickup.position
        ..rotation = vm.Quaternion.axisAngle(vm.Vector3(0, 1, 0), math.pi / 2)
        ..add(gunOnly);
      scene.add(node);
      _pickupNodes[pickup.id] = node;
    }
  }

  Future<void> _loadGroundCover() async {
    final fern = GameSceneSpace.imported(
      await loadScene('assets/resources/models/fern_02.glb'),
    );
    final grass = GameSceneSpace.imported(
      await loadScene('assets/resources/models/grass_medium_01.glb'),
    );
    if (_disposed) return;
    Node plant(Node template, vm.Vector3 position, double height, double yaw) {
      final node = template.clone();
      final bounds = node.combinedLocalBounds!;
      final scale = height / (bounds.max.y - bounds.min.y);
      final center = (bounds.min + bounds.max) * .5;
      node.raycastable = false;
      final metric = Node(name: 'vegetation metric frame')
        ..scale = vm.Vector3.all(scale)
        ..position = vm.Vector3(-center.x, -bounds.min.y, -center.z) * scale
        ..add(node);
      return Node(name: 'ground cover')
        ..position = position
        ..rotation = vm.Quaternion.axisAngle(vm.Vector3(0, 1, 0), yaw)
        ..add(metric);
    }

    for (final setup in game.arena.groundCover.plants) {
      final detail = plant(
        setup.variant == 1 ? fern : grass,
        vm.Vector3.zero(),
        setup.height,
        setup.yaw,
      );
      final node = Node(name: 'ground cover visibility group')
        ..position =
            setup.position +
            vm.Vector3(
              0,
              game.arena.terrain.height(setup.position.x, setup.position.z),
              0,
            )
        ..add(detail);
      scene.add(node);
      _vegetation.add(VisibleInstance(root: node, levels: [detail]));
    }
  }

  void setPaused(bool paused) {
    _effects.pause(paused);
    _combat.pause(paused);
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
  ) {
    final data = buildSurfaceBox(size);
    return Node(
        name: name,
        mesh: Mesh(
          MeshGeometry.fromArrays(
            positions: data.positions,
            normals: data.normals,
            texCoords: data.texCoords,
            tangents: data.tangents,
            indices: data.indices,
          ),
          material,
        ),
      )
      ..position = center
      ..addComponent(
        Collider(shape: BoxShape(halfExtents: size * .5), collisionLayer: 1),
      );
  }

  void dispose() {
    _disposed = true;
    scene.dispose();
    _materials.dispose();
    _effects.dispose();
    _combat.dispose();
  }
}
