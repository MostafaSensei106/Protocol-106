import 'dart:io';

import '../tool/animation/reload_clip_baker.dart';
import '../tool/animation/source_rig.dart';

import 'package:flutter_scene/scene.dart';
// Fixture timelines use the engine's exact resolver; production uses parsed clips.
import 'package:flutter_scene/src/animation.dart'
    show AnimationChannel, AnimationProperty, BindKey, PropertyResolver;
import 'package:flutter_test/flutter_test.dart';
import 'package:protocol106_client/core/animation/pose_composer.dart';
import 'package:protocol106_client/core/animation/skeletal_clip_layer.dart';
import 'package:protocol106_client/features/training/game/animation_profile.dart';
import 'package:protocol106_client/features/training/game/universal_arms_rig.dart';
import 'package:protocol106_client/features/training/game/weapon_state.dart';
import 'package:protocol106_client/features/training/game/viewmodel_arms.dart'
    show turnArmBone;
import 'package:vector_math/vector_math.dart';

void main() {
  test('one joint hierarchy preserves each authored pose and matching skin bind variant', () {
    final rigs = [
      'm4a1',
      'm1911',
      'scarl',
      'mp5a5',
      'shotgun',
      'm24',
    ].map(sourceRig).toList();
    final expected = {
      for (final rig in rigs)
        rig.id: {
          for (final name in ['Hand_L', 'Hand_R', 'UpArm_L', 'Forearm_L'])
            name: rig.model.getChildByName(name)!.globalTransform.clone(),
        },
    };
    final muzzles = {for (final rig in rigs) rig.id: rig.muzzle!.clone()};
    final drawMatrices = {
      for (final rig in rigs)
        rig.id: [
          for (var i = 0; i < 68; i++)
            rig.model
                    .getChildByName('FPArms')!
                    .skin!
                    .joints[i]!
                    .globalTransform *
                rig.model
                    .getChildByName('FPArms')!
                    .skin!
                    .inverseBindMatrices[i],
        ],
    };
    final skin = rigs.first.model.getChildByName('FPArms')!.skin;
    final arms = UniversalArmsRig(rigs);
    expect(arms.jointCount, 68);
    for (final rig in [...rigs, rigs.first, rigs[1], rigs.first]) {
      arms.prepare(rig.id);
      expect(identical(arms.root.getChildByName('FPArms')!.skin, skin), isTrue);
      expect(
        rigs.where((r) => r.model.getChildByName('FPRig') != null).length,
        1,
      );
      for (final entry in expected[rig.id]!.entries) {
        final actual = arms.root.getChildByName(entry.key)!.globalTransform;
        for (var i = 0; i < 16; i++) {
          expect(
            actual[i],
            closeTo(entry.value[i], 1e-5),
            reason: '${rig.id}/${entry.key}/$i',
          );
        }
      }
      final liveSkin = arms.root.getChildByName('FPArms')!.skin!;
      for (var joint = 0; joint < 68; joint++) {
        final draw =
            liveSkin.joints[joint]!.globalTransform *
            liveSkin.inverseBindMatrices[joint];
        for (var element = 0; element < 16; element++) {
          expect(
            draw[element],
            closeTo(drawMatrices[rig.id]![joint][element], 1e-5),
            reason: '${rig.id}: shader matrix $joint/$element',
          );
        }
      }
      expect((rig.muzzle! - muzzles[rig.id]!).length, closeTo(0, 1e-6));
      expect(arms.leftWrist.parent!.name, 'Hand_L');
      expect(
        arms.leftWrist.globalTransform.getTranslation(),
        arms.root.getChildByName('Hand_L')!.globalTransform.getTranslation(),
      );
    }
  });

  test(
    'retargeting restores base before IK and cannot accumulate reload offsets',
    () {
      final rifle = sourceRig('m4a1'), pistol = sourceRig('m1911');
      final arms = UniversalArmsRig([rifle, pistol]);
      final weapon = WeaponState()
        ..ammo = 4
        ..reload();
      weapon.reloadRemaining = weapon.type.reloadSeconds * .55;
      rifle.update(weapon);
      final once = arms.leftWrist.globalTransform.clone();
      rifle.update(weapon);
      for (var i = 0; i < 16; i++) {
        expect(arms.leftWrist.globalTransform[i], closeTo(once[i], 1e-5));
      }
      arms.prepare('m1911');
      rifle.update(weapon);
      for (var i = 0; i < 16; i++) {
        expect(arms.leftWrist.globalTransform[i], closeTo(once[i], 1e-5));
      }
      weapon.reloadRemaining = 0;
      rifle.update(weapon);
      final restored = arms.leftWrist.globalTransform.getTranslation();
      arms.prepare('m4a1');
      expect(
        (arms.leftWrist.globalTransform.getTranslation() - restored).length,
        lessThan(1e-5),
      );
    },
  );

  test(
    'incompatible arm hierarchies fail before detaching imported content',
    () {
      final rifle = sourceRig('m4a1'), pistol = sourceRig('m1911');
      final rigNode = pistol.model.getChildByName('FPRig')!;
      pistol.model.getChildByName('Hand_L')!.name = 'incompatible';
      expect(() => UniversalArmsRig([rifle, pistol]), throwsArgumentError);
      expect(rigNode.parent, isNotNull);
      expect(rifle.model.getChildByName('FPRig'), isNotNull);
    },
  );

  test('pose composition has ordered independent layers and shortest quaternion blends', () {
    final q = Quaternion.axisAngle(Vector3(0, 1, 0), 2.7);
    final opposite = Quaternion(-q.x, -q.y, -q.z, -q.w);
    final blended = shortestRotationBlend(q, opposite, .5);
    expect(
      blended.asRotationMatrix().entry(0, 0),
      closeTo(q.asRotationMatrix().entry(0, 0), 1e-6),
    );
    final a = Quaternion.axisAngle(Vector3(1, 0, 0), .5),
        b = Quaternion.axisAngle(Vector3(0, 1, 0), .7);
    final hip = Vector3(.2, -.3, .5), aim = Vector3(0, -.1, .3);
    final pose = composeViewmodelPose(
      hip: hip,
      aim: aim,
      hipRotation: Quaternion.identity(),
      ads: .5,
      layers: [
        PoseLayer(
          PoseLayerKind.locomotion,
          offset: Vector3(0, -.04, 0),
          rotation: a,
        ),
        PoseLayer(
          PoseLayerKind.feedback,
          offset: Vector3(0, 0, -.02),
          rotation: b,
        ),
      ],
    );
    expect((pose.position - Vector3(.1, -.24, .38)).length, lessThan(1e-6));
    expect(
      (pose.rotation.rotated(Vector3(0, 0, 1)) -
              (a * b).rotated(Vector3(0, 0, 1)))
          .length,
      lessThan(1e-6),
    );
    expect(hip, Vector3(.2, -.3, .5));
    expect(
      () => composeViewmodelPose(
        hip: hip,
        aim: aim,
        hipRotation: q,
        ads: 0,
        layers: [
          PoseLayer(PoseLayerKind.feedback),
          PoseLayer(PoseLayerKind.feedback),
        ],
      ),
      throwsArgumentError,
    );
  });

  test('breathing yields to ADS, movement and accessibility settings', () {
    final base = breathingOffset(
      1,
      motionScale: 1,
      ads: 0,
      movementWeight: 0,
      amplitude: .003,
    );
    expect(base.length, greaterThan(0));
    for (final values in [(0.0, 0.0, 0.0), (1.0, 1.0, 0.0), (1.0, 0.0, 1.0)]) {
      expect(
        breathingOffset(
          1,
          motionScale: values.$1,
          ads: values.$2,
          movementWeight: values.$3,
          amplitude: .003,
        ),
        Vector3.zero(),
      );
    }
  });

  test('manual skeletal sampling respects masks and survives scene prepass after IK', () {
    final root = Node(name: 'rig'),
        arm = Node(name: 'arm'),
        gun = Node(name: 'gun');
    root
      ..add(arm)
      ..add(gun);
    Animation clip(String name, double end) => Animation(
      name: name,
      channels: [
        for (final target in ['arm', 'gun'])
          AnimationChannel(
            bindTarget: BindKey(
              nodeName: target,
              property: AnimationProperty.translation,
            ),
            resolver: PropertyResolver.makeTranslationTimeline(
              [0, 2],
              [Vector3.zero(), Vector3(end, 0, 0)],
            ),
          ),
      ],
    );
    final layer = SkeletalClipLayer(
      root,
      [clip('reload', 2), clip('equip', 4)],
      bones: {'arm'},
    );
    layer.sample('reload', .5);
    expect(arm.position.x, closeTo(1, 1e-6));
    expect(gun.position, Vector3.zero());
    arm.position = Vector3(9, 0, 0); // Simulates the final IK correction.
    root.scenePrePass(1 / 30);
    expect(arm.position.x, 9);
    layer.sample('reload', .5);
    expect(arm.position.x, closeTo(1, 1e-6));
    layer.sample('equip', .5);
    expect(arm.position.x, closeTo(2, 1e-6));
    layer.sampleBlend({
      'reload': const SkeletalSample(.5, weight: .5),
      'equip': const SkeletalSample(.5, weight: .5),
    });
    expect(arm.position.x, closeTo(1.5, 1e-6));
    layer.sampleBlend({
      'reload': const SkeletalSample(.5),
      'equip': const SkeletalSample(.5),
    });
    expect(arm.position.x, closeTo(1.5, 1e-6));
    layer.sample('equip', .5);
    layer.sample(null, 0);
    expect(arm.position.x, closeTo(2, 1e-6));
    expect(() => layer.sample('missing', 0), throwsArgumentError);
    expect(() => layer.sample('equip', double.nan), throwsArgumentError);
  });

  test('baked reload library is reproducible and matches source choreography after retargeting', () async {
    final bytes = File('assets/animations/fps_reload.glb').readAsBytesSync();
    expect(bakeReloadLibrary(), bytes);
    final library = await Node.fromGlbBytes(bytes);
    expect(library.parsedAnimations.length, 6);
    expect(library.parsedAnimations.every((clip) => clip.endTime == 1), isTrue);
    final ids = ['m4a1', 'm1911', 'scarl', 'mp5a5', 'shotgun', 'm24'];
    final rigs = ids.map(sourceRig).toList();
    final arms = UniversalArmsRig(rigs);
    final referenceRigs = ids.map(sourceRig).toList();
    UniversalArmsRig(referenceRigs);
    for (final rig in rigs) {
      rig.setSkeletalAnimations(library.parsedAnimations);
      final reference = referenceRigs.firstWhere((r) => r.id == rig.id);
      final transform = Quaternion.euler(.1, .7, -.05);
      Node(name: 'world')
        ..rotation = transform
        ..add(rig.frame);
      Node(name: 'world')
        ..rotation = transform
        ..add(reference.frame);
      final type = WeaponType.values.firstWhere(
        (t) => t != WeaponType.unarmed && t.model == 'fp_${rig.id}',
      );
      for (final progress in [0.0, .125, .18, .37, .5, .61, .83, .875, 1.0]) {
        final weapon = WeaponState()
          ..switchTo(type, rounds: 1)
          ..reloadRemaining = type.reloadSeconds * (1 - progress);
        reference.update(weapon);
        rig.update(weapon);
        final expected = reference.model
            .getChildByName('Hand_L')!
            .globalTransform
            .getTranslation();
        expect(
          (arms.leftWrist.globalTransform.getTranslation() - expected).length,
          lessThan(.012),
          reason: '${rig.id} at $progress',
        );
      }
    }
  });

  test(
    'IK turns toward the world target under reflected and scaled parent bases',
    () {
      for (final reflection in [-1.0, 1.0]) {
        final parent = Node(
          name: 'import basis',
          localTransform: Matrix4.compose(
            Vector3(2, 3, -4),
            Quaternion.euler(.2, .7, -.3),
            Vector3(reflection, 2, .5),
          ),
        );
        final arm = Node(name: 'arm')..rotation = Quaternion.euler(.3, -.2, .4);
        final end = Node(name: 'end')..position = Vector3(0, 1, 0);
        parent.add(arm);
        arm.add(end);
        final from =
            end.globalTransform.getTranslation() -
            arm.globalTransform.getTranslation();
        final toward = Vector3(.6, .2, .7).normalized();
        turnArmBone(arm, from, toward);
        final actual =
            (end.globalTransform.getTranslation() -
                    arm.globalTransform.getTranslation())
                .normalized();
        expect(actual.dot(toward), closeTo(1, 1e-5));
        expect(arm.scale.x, closeTo(1, 1e-5));
        expect(arm.scale.y, closeTo(1, 1e-5));
        expect(arm.scale.z, closeTo(1, 1e-5));
      }
    },
  );

  test('animation families are shared while alignment and reload style remain authored', () {
    expect(
      WeaponAnimationProfile.forWeapon(WeaponType.rifle).family,
      WeaponAnimationProfile.forWeapon(WeaponType.carbine).family,
    );
    expect(
      WeaponAnimationProfile.forWeapon(WeaponType.pistol).adsDistance,
      .38,
    );
    expect(
      WeaponAnimationProfile.forWeapon(WeaponType.shotgun).handStyle,
      ReloadHandStyle.shells,
    );
    expect(
      WeaponAnimationProfile.forWeapon(WeaponType.sniper).handStyle,
      ReloadHandStyle.receiver,
    );
    expect(
      WeaponAnimationProfile.forWeapon(WeaponType.rifle).reloadClip,
      'reload_m4a1',
    );
  });
}
