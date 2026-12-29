import 'dart:math' as math;
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_scene/scene.dart';
import 'package:flutter_scene/physics.dart';
import 'package:vector_math/vector_math.dart' as vm;

import '../../../core/audio/game_audio.dart';
import '../../../core/settings/game_settings.dart';
import '../../../core/physics/scene_body_component.dart';
import '../../../core/levels/level_lod.dart';
import '../../../core/rendering/lighting_definition.dart';
import '../../../core/rendering/scene_lighting_controller.dart';
import '../../../core/rendering/game_scene_space.dart';
import '../../../core/rendering/scene_sky.dart';
import '../../../core/rendering/night_lamps.dart';
import '../../../core/rendering/level_surfaces.dart';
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
import 'coastal_water.dart';
import 'facility_environment.dart';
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
  final _facilityGeometry = FacilityGeometryCache();
  final physics = PhysicsWorld(BasicSimulation());
  final _vegetation = <VisibleInstance>[];
  ({int hidden, int visible}) visibilityStats = (hidden: 0, visible: 0);
  GameSettings? _settings;
  SceneLightingController? _lighting;
  TextureSource? _skyPhoto;
  CoastalWater? _water;
  int get waterUpdateMicros => _water?.lastUpdateMicros ?? 0;
  int get waterPeakUpdateMicros => _water?.peakUpdateMicros ?? 0;
  final _nightLamps = NightLamps();
  final _viewRig = Node(name: 'view rig');
  final _weaponRig = Node(name: 'weapon animation rig');
  final _glassNodes = <ArenaBox, Node>{};
  final _glassShardNodes = <int, Node>{};
  MeshGeometry? _glassShardGeometry;
  PhysicallyBasedMaterial? _glassShardMaterial;
  int _glassRevision = -1;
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
  int _lastImpactSequence = 0, _effectsRevision = -1;
  double _pickTimer = 0;
  late Node _flash;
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

  Future<void> load({GameSettings settings = const GameSettings()}) async {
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
    if (game.level == null) {
      _skyPhoto = await loadTexture(
        'assets/resources/environment/coastal_sky.jpg',
      );
      if (_disposed) {
        unawaited(
          releaseTexture('assets/resources/environment/coastal_sky.jpg'),
        );
        return;
      }
      source.parameters
        ..setTextureSource('coast_sky', _skyPhoto!)
        ..setFloat('coast_sky_mix', 1);
    }
    final definition = await SceneLightingController.loadDefinition(
      facility: game.level == null,
    );
    if (_disposed) return;
    final lighting = _lighting = SceneLightingController(
      scene,
      SceneSky(source),
      definition,
    );
    await lighting.initialize(settings);
    if (_disposed) return;
    _viewRig.shadowCastingMode = ShadowCastingMode.off;
    lighting.excludeFromCaptures(_viewRig);
    scene.root.addComponent(physics);
    scene.add(
      Node(name: 'player physics body')..addComponent(
        SceneBodyComponent(
          game.player.body,
          height: () => game.player.bodyHeight,
        ),
      ),
    );
    final dark = _material(
      vm.Vector3(0.045, 0.065, 0.075),
      metallic: 0.35,
      roughness: 0.65,
    );
    final grout = _material(vm.Vector3(.055, .06, .065), roughness: .96);
    final orange = _material(
      vm.Vector3(0.68, 0.12, 0.12),
      metallic: 0.1,
      roughness: 0.48,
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
        lighting.addLight(
          RigLightDefinition(
            id: light.id,
            kind: RigLightKind.point,
            position: light.position,
            target: light.position + vm.Vector3(0, -1, 0),
            color: light.color,
            intensity: light.intensity,
            range: 0,
          ),
        );
      }
    } else {
      _water = buildFacilityEnvironment(
        scene,
        _materials,
        _facilityGeometry,
        lighting: lighting,
        simulationTime: () => game.elapsed,
      );
      _water!.reflector.excludeNodes!.add(_viewRig);
      await _water!.loadSpray();
      if (_disposed) return;
      for (var i = 0; i < game.arena.boxes.length; i++) {
        final box = game.arena.boxes[i];
        if (box.name.startsWith('campus asphalt road')) {
          scene.add(
            Node(name: box.name)
              ..position = box.center
              ..raycastable = false
              ..addComponent(
                Collider(
                  shape: BoxShape(halfExtents: box.size * .5),
                  collisionLayer: 1,
                ),
              ),
          );
          continue;
        }
        final blockNode =
            _box(
                box.name.isEmpty ? 'arena block $i' : box.name,
                box.center,
                box.localSize,
                switch (box.kind) {
                  ArenaBoxKind.platform => _materials.wood,
                  ArenaBoxKind.rangeWall => _materials.facade,
                  ArenaBoxKind.rangeRoof => _materials.cladding,
                  ArenaBoxKind.rangeFloor => grout,
                  ArenaBoxKind.rangeGlass => _materials.glazing,
                  ArenaBoxKind.asphalt => _materials.asphalt,
                  ArenaBoxKind.cladding => _materials.cladding,
                  ArenaBoxKind.shutter => _materials.shutter,
                  ArenaBoxKind.rust => _materials.rust,
                  ArenaBoxKind.timber => _materials.timber,
                  ArenaBoxKind.brick => _materials.brick,
                  ArenaBoxKind.rubber => _materials.rubber,
                  ArenaBoxKind.gravel => _materials.floor,
                  ArenaBoxKind.rangeFrame => dark,
                  ArenaBoxKind.rangeBalcony => _materials.deck,
                  ArenaBoxKind.rack => _materials.deck,
                  ArenaBoxKind.container => _materials.metal,
                  ArenaBoxKind.cover => _materials.facade,
                  _ => _materials.wood,
                },
              )
              ..shadowCastingMode = box.kind == ArenaBoxKind.rangeGlass
                  ? ShadowCastingMode.off
                  : ShadowCastingMode.on;
        if (box.rotation case final rotation?) blockNode.rotation = rotation;
        scene.add(blockNode);
        if (box.kind == ArenaBoxKind.rangeGlass) _glassNodes[box] = blockNode;
        if (box.kind == ArenaBoxKind.rack) {
          scene.add(
            _box(
              'cover top $i',
              box.center + vm.Vector3(0, box.size.y / 2 + 0.025, 0),
              vm.Vector3(box.size.x + 0.03, 0.05, box.size.z + 0.03),
              orange,
            ),
          );
        }
      }
      if (game.arena.groundCover.plants.isNotEmpty) await _loadGroundCover();
    }
    if (_disposed) return;
    for (final x in game.level == null ? <double>[] : [-8.0, 8.0]) {
      for (final z in [-7.5, 7.5]) {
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
    for (var i = 0; i < _nightLamps.emitters.length; i++) {
      lighting.adoptNightSpot('level night lamp $i', _nightLamps.emitters[i]);
    }
    if (_nightLamps.bulb case final bulb?) {
      lighting.bindEmission(bulb, nightOnly: true);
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
    await _effects.load(scene, _weaponRig);
    await _combat.load(scene);
    if (_disposed) {
      _effects.dispose();
      _combat.dispose();
      return;
    }
    void disableViewShadows(Node node) {
      node.shadowCastingMode = ShadowCastingMode.off;
      for (final child in node.children) {
        disableViewShadows(child);
      }
    }

    disableViewShadows(_viewRig);
    lighting.refreshCaptureExclusions();
    _syncPickups();
    applySettings(settings);
    update(0, settings);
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
    _settings = settings;
    _lighting?.applySettings(settings);
    _lighting?.update(0, game.player.eye, settings, animateSky: false);
  }

  void update(double dt, GameSettings settings, {double aspectRatio = 16 / 9}) {
    applySettings(settings);
    final safeDt = dt.clamp(0.0, 0.05);
    if (_effectsRevision != game.effectsRevision) {
      _effectsRevision = game.effectsRevision;
      _effects.reset();
      _lighting?.resetExposure();
      _lastShot = 0;
    }
    _lighting?.update(
      safeDt,
      game.player.eye,
      settings,
      animateSky: skyUpdatesEnabled,
      cameraMoving:
          game.player.velocity.length2 > .04 ||
          (game.player.yaw - _lastYaw).abs() > .001 ||
          (game.player.pitch - _lastPitch).abs() > .001,
    );
    _water?.update(
      safeDt,
      simulationTime: game.elapsed,
      sunDirection: _lighting?.frame.sunDirection,
      daylight: _lighting?.frame.daylight ?? 1,
      highQuality: settings.graphicsPreset == GraphicsPreset.high,
    );
    _syncGlass();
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
            ? 75
            : high
            ? 240
            : 165,
      )) {
        instance.setLevel(-1);
        hidden++;
      } else {
        instance.setLevel(0);
        final phase =
            game.elapsed * 1.4 +
            instance.center.x * .35 +
            instance.center.z * .22;
        instance.root.rotation = vm.Quaternion.euler(
          .035 * math.sin(phase),
          0,
          .025 * math.sin(phase * .7),
        );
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
        null,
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
    for (final hit in game.shotImpacts) {
      if (hit.sequence > _lastImpactSequence) {
        _effects.impact(hit);
        _lastImpactSequence = hit.sequence;
      }
    }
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
    for (var i = 0; i < _targetNodes.length; i++) {
      final target = game.targets[i];
      _targetNodes[i].position = target.position;
      _targetNodes[i].rotation = vm.Quaternion.axisAngle(
        vm.Vector3(0, 1, 0),
        target.yaw,
      );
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
      if (_pickupNodes[pickup.id] case final existing?) {
        existing.position = pickup.position;
        existing.rotation = pickup.rotation;
        continue;
      }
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
        ..rotation = pickup.rotation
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

  void _syncGlass() {
    if (_glassRevision != game.glass.revision) {
      _glassRevision = game.glass.revision;
      for (final entry in _glassNodes.entries) {
        final broken = game.glass.broken.contains(entry.key);
        if (broken && entry.value.parent != null) {
          scene.root.remove(entry.value);
        }
        if (!broken && entry.value.parent == null) scene.add(entry.value);
      }
    }
    final alive = game.glass.shards.map((shard) => shard.id).toSet();
    for (final id
        in _glassShardNodes.keys.where((id) => !alive.contains(id)).toList()) {
      scene.root.remove(_glassShardNodes.remove(id)!);
    }
    _glassShardGeometry ??= MeshGeometry.fromArrays(
      positions: Float32List.fromList([-.5, -.5, 0, .5, -.5, 0, -.2, .5, 0]),
      normals: Float32List.fromList([0, 0, 1, 0, 0, 1, 0, 0, 1]),
      texCoords: Float32List.fromList([0, 0, 1, 0, .3, 1]),
      indices: [0, 1, 2],
    );
    _glassShardMaterial ??= PhysicallyBasedMaterial()
      ..baseColorFactor = vm.Vector4(.28, .51, .59, .62)
      ..alphaMode = AlphaMode.blend
      ..roughnessFactor = .2
      ..metallicFactor = 0
      ..doubleSided = true;
    for (final shard in game.glass.shards) {
      final node = _glassShardNodes.putIfAbsent(shard.id, () {
        final node =
            Node(
                name: 'physical glass shard ${shard.id}',
                mesh: Mesh(_glassShardGeometry!, _glassShardMaterial!),
              )
              ..shadowCastingMode = ShadowCastingMode.off
              ..raycastable = false;
        scene.add(node);
        return node;
      });
      node.position = shard.body.position;
      node.rotation = shard.body.rotation;
      node.scale = shard.scale * ((12 - shard.age) / 1.5).clamp(0.0, 1.0);
    }
  }

  void setPaused(bool paused) {
    _water?.setPaused(paused);
    _lighting?.setPaused(paused);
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
    return Node(
        name: name,
        mesh: Mesh(
          _facilityGeometry.box(
            size,
            tileMeters: identical(material, _materials.deck) ? .6 : 2,
          ),
          material,
        ),
      )
      ..position = center
      ..shadowStatic = true
      ..addComponent(
        Collider(shape: BoxShape(halfExtents: size * .5), collisionLayer: 1),
      );
  }

  void dispose() {
    _disposed = true;
    _lighting?.dispose();
    _water?.dispose();
    scene.dispose();
    _facilityGeometry.clear();
    if (_skyPhoto != null) {
      unawaited(releaseTexture('assets/resources/environment/coastal_sky.jpg'));
      _skyPhoto = null;
    }
    _materials.dispose();
    _effects.dispose();
    _combat.dispose();
  }
}
