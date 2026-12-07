import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import 'viewmodel_arms.dart' show placeArm;
import 'animation_profile.dart';
import '../../../core/animation/skeletal_clip_layer.dart';
import '../../../core/animation/pose_composer.dart';
import 'weapon_state.dart';

/// Authored weapon-specific arms. No bounding-box centering of the grip frame.
class DetailedWeaponRig {
  DetailedWeaponRig(
    this.model,
    this.id,
    this.profile, {
    WeaponAnimationProfile? animationProfile,
  }) : animationProfile =
           animationProfile ?? WeaponAnimationProfile.forModel(id) {
    _walk(model, (node) {
      _nodes[node.name] = node;
      node.shadowCastingMode = ShadowCastingMode.off;
      node.raycastable = false;
    });
    // Preserve the importer's handedness conversion. Replacing the imported
    // root scale would reverse its Z axis a second time and face the muzzle
    // back at the camera. Apply metres on a separate parent instead.
    frame = Node(name: '$id metric frame')
      ..scale = vm.Vector3.all(.5)
      ..add(model);
    final hip = profile['hip'] as Map<String, dynamic>;
    final position = hip['pos'] as List;
    final bore = hip['boreRef'] as List;
    final rotation = hip['rot'] as List;
    hipRotation = vm.Quaternion.euler(
      (rotation[0] as num) * math.pi / 180,
      -(rotation[1] as num) * math.pi / 180,
      (rotation[2] as num) * math.pi / 180,
    );
    hipPosition =
        vm.Vector3(
          (position[0] as num).toDouble(),
          (position[2] as num).toDouble(),
          (position[1] as num).toDouble(),
        ) -
        hipRotation.rotated(
          vm.Vector3(
            (bore[0] as num).toDouble(),
            (bore[2] as num).toDouble(),
            (bore[1] as num).toDouble(),
          ),
        );
    if (id != 'm1911') hipPosition.add(vm.Vector3(.015, -.035, .055));
    final sight = this.animationProfile.sightPosition;
    aimPosition =
        vm.Vector3(0, 0, this.animationProfile.adsDistance) -
        vm.Vector3(sight.x, sight.y, -sight.z) * .5;
    final correction = this.animationProfile.supportArmOffset;
    final localOffset = vm.Vector3(correction[0], correction[1], correction[2]);
    if (localOffset.length2 > 0) {
      final delta =
          model.globalTransform.transform3(localOffset) -
          model.globalTransform.getTranslation();
      for (final name in ['Arm_L', 'IK_Hand_Cntrl_L']) {
        final node = _nodes[name];
        if (node != null) {
          node.globalTransform = node.globalTransform.clone()
            ..setTranslation(node.globalTransform.getTranslation() + delta);
        }
      }
    }
    for (final name in [
      'Hand_L',
      'ChargingHandle',
      'UpArm_L',
      'Forearm_L',
      'IK_Hand_Cntrl_L',
      'Magazine',
      'Bolt',
      'Slide',
      'Pump',
    ]) {
      final node = _nodes[name];
      if (node != null) _rest[node] = (node.position, node.rotation);
    }
  }
  final WeaponAnimationProfile animationProfile;
  void Function()? _prepareArms;
  Set<String> _sharedBones = {};
  SkeletalClipLayer? _skeletalLayer;
  List<Animation>? _skeletalAnimations;
  void setSkeletalAnimations(Iterable<Animation> animations) {
    final library = List<Animation>.of(animations);
    for (final name in [
      animationProfile.idleClip,
      animationProfile.reloadClip,
    ].whereType<String>()) {
      if (!library.any((clip) => clip.name == name)) {
        throw ArgumentError('$id: missing configured clip $name');
      }
    }
    _skeletalAnimations = library;
    _skeletalLayer = null;
  }

  void bindSharedArms(
    Map<String, Node> nodes,
    void Function() prepare,
    Set<String> bones,
  ) {
    _rest.removeWhere((node, _) => nodes.containsKey(node.name));
    _nodes.addAll(nodes);
    _prepareArms = prepare;
    _sharedBones = Set.of(bones);
    _skeletalLayer = null;
  }

  final Node model;
  late final Node frame;
  final String id;
  final Map<String, dynamic> profile;
  final _nodes = <String, Node>{};
  final _rest = <Node, (vm.Vector3, vm.Quaternion)>{};
  late final vm.Vector3 hipPosition, aimPosition;
  late final vm.Quaternion hipRotation;

  static Future<Map<String, Map<String, dynamic>>> profiles() async {
    final data = jsonDecode(
      await rootBundle.loadString('assets/resources/detailed_weapons.json'),
    ) as List;
    return {
      for (final item in data)
        item['id'] as String: item['profile'] as Map<String, dynamic>,
    };
  }

  static void _walk(Node root, void Function(Node) visit) {
    visit(root);
    for (final child in root.children) {
      _walk(child, visit);
    }
  }

  vm.Vector3 _position(Node node) => node.globalTransform.getTranslation();
  vm.Vector3? get muzzle =>
      _nodes['MuzzleSocket']?.globalTransform.getTranslation();
  vm.Vector3? get ejection =>
      _nodes['EjectionPort']?.globalTransform.getTranslation();
  vm.Vector3? get grip => _nodes['GripR']?.globalTransform.getTranslation();

  void update(WeaponState weapon) {
    _prepareArms?.call();
    final clipName = weapon.reloading
        ? animationProfile.reloadClip
        : animationProfile.idleClip;
    final skeletalReload =
        _prepareArms != null && _skeletalAnimations != null && clipName != null;
    if (skeletalReload) {
      _skeletalLayer ??= SkeletalClipLayer(
        model,
        _skeletalAnimations!.where(
          (clip) =>
              clip.name == animationProfile.reloadClip ||
              clip.name == animationProfile.idleClip,
        ),
        bones: _sharedBones,
      );
      _skeletalLayer!.sample(
        clipName,
        weapon.reloading ? weapon.reloadProgress : 0,
      );
    }

    for (final entry in _rest.entries) {
      entry.key
        ..position = entry.value.$1
        ..rotation = entry.value.$2;
    }
    _nodes['Magazine']?.visible = true;
    if (!weapon.reloading) {
      if (weapon.flash > 0 && !animationProfile.cartridgeReload) {
        final blowback = math.sin(
          (weapon.flash / 0.055).clamp(0.0, 1.0) * math.pi,
        );
        final bolt =
            _nodes['Slide'] ?? _nodes['Bolt'] ?? _nodes['ChargingHandle'];
        if (bolt != null && _rest.containsKey(bolt)) {
          bolt.position =
              _rest[bolt]!.$1 +
              vm.Vector3(0, 0, blowback * (id == 'm1911' ? .055 : .065));
        }
      }
      return;
    }
    final t = weapon.reloadProgress;
    double smooth(double from, double to) {
      final x = ((t - from) / (to - from)).clamp(0.0, 1.0);
      return x * x * (3 - 2 * x);
    }

    vm.Vector3 localOffset(vm.Vector3 v) =>
        model.globalTransform.transform3(v) -
        model.globalTransform.getTranslation();
    final magazine = _nodes['Magazine'];
    if (magazine != null) magazine.visible = true;
    var drop = (smooth(.17, .35) - smooth(.44, .59)) * .48;
    if (animationProfile.handStyle == ReloadHandStyle.shells) drop = 0;
    if (magazine != null && _rest.containsKey(magazine)) {
      magazine.position =
          _rest[magazine]!.$1 + vm.Vector3(-drop * .16, -drop, 0);
      magazine.rotation =
          _rest[magazine]!.$2 *
          vm.Quaternion.axisAngle(vm.Vector3(0, 0, 1), drop * .3);
      magazine.visible = !(t > .36 && t < .44);
    }
    final bolt = _nodes['ChargingHandle'] ?? _nodes['Bolt'] ?? _nodes['Slide'];
    if (bolt != null && _rest.containsKey(bolt)) {
      bolt.position =
          _rest[bolt]!.$1 +
          vm.Vector3(0, 0, math.sin(smooth(.80, .92) * math.pi) * .075);
    }
    if (skeletalReload) return;
    final up = _nodes['UpArm_L'], fore = _nodes['Forearm_L'];
    final end = _nodes['BoneTwist_01L_end'] ?? _nodes['BoneTwist_01.L_end'];
    final control = _nodes['IK_Hand_Cntrl_L'];
    if (up == null || fore == null || end == null || control == null) return;
    final restHand = _position(control);
    final socket = _nodes['MagazineGripSocket'];
    final well = socket != null ? _position(socket) : restHand;
    final reach = smooth(.02, .17) * (1 - smooth(.62, .73));
    var target = restHand * (1 - reach) + well * reach;
    final handle = _nodes['ChargingHandle'];
    if (handle != null) {
      final boltReach = smooth(.73, .80) * (1 - smooth(.89, .98));
      final handleAt = _position(handle);
      target = target * (1 - boltReach) + handleAt * boltReach;
    }
    if (animationProfile.handStyle == ReloadHandStyle.receiver) {
      final receiver = _nodes['EjectionPort'];
      final port = receiver != null ? _position(receiver) : restHand;
      final load = math.sin(smooth(.15, .85) * math.pi);
      target = restHand * (1 - load) + port * load;
      target += localOffset(
        vm.Vector3(0, -math.sin(t * math.pi * 4).abs() * .07 * load, 0),
      );
    }
    if (animationProfile.handStyle == ReloadHandStyle.shells) {
      final cycle = math
          .sin(((t - .12) / .68 * 4).clamp(0.0, 4.0) * math.pi)
          .abs();
      target =
          restHand + localOffset(vm.Vector3(-.025, -.20 * cycle, -.12 * reach));
    }
    final shoulder = _position(up);
    placeArm(
      upper: up,
      forearm: fore,
      end: end,
      control: control,
      target: target,
      pole:
          shoulder +
          model.globalTransform.transform3(vm.Vector3(-.7, -.9, .2)) -
          model.globalTransform.getTranslation(),
    );
    final hand = _nodes['Hand_L'];
    if (hand != null && socket != null && hand.parent != null && reach > 0) {
      final desired = vm.Quaternion.identity();
      (vm.Matrix4.inverted(hand.parent!.globalTransform) *
              socket.globalTransform)
          .decompose(vm.Vector3.zero(), desired, vm.Vector3.zero());
      final rest = hand.rotation;
      // The authored wrist retains its grip orientation through extraction.
      final blend = reach * .25;
      hand.rotation = shortestRotationBlend(rest, desired, blend);
    }
  }
}
