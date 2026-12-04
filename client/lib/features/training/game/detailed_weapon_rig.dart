import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import 'viewmodel_arms.dart' show solveArm;
import 'weapon_state.dart';

/// Authored weapon-specific arms. No bounding-box centering of the grip frame.
class DetailedWeaponRig {
  DetailedWeaponRig(this.model, this.id, this.profile) {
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
    final sight = switch (id) {
      'm4a1' => vm.Vector3(0, .2498, .255),
      'scarl' => vm.Vector3(0, .2655, .2311),
      'mp5a5' => vm.Vector3(0, .238, .0978),
      'm1911' => vm.Vector3(0, .1297, .1299),
      'shotgun' => vm.Vector3(0, .16, 0),
      _ => vm.Vector3(0, .21, .06),
    };
    aimPosition =
        vm.Vector3(0, 0, id == 'm1911' ? .38 : .30) -
        vm.Vector3(sight.x, sight.y, -sight.z) * .5;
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
  vm.Quaternion _rotation(Node node) {
    final q = vm.Quaternion.identity();
    node.globalTransform.decompose(vm.Vector3.zero(), q, vm.Vector3.zero());
    return q;
  }

  void _turn(Node node, vm.Vector3 from, vm.Vector3 to) {
    if (from.length2 < 1e-8 || to.length2 < 1e-8) return;
    final desired = vm.Quaternion.fromTwoVectors(from, to) * _rotation(node);
    node.rotation = _rotation(node.parent!).inverted() * desired;
  }

  vm.Vector3? get muzzle =>
      _nodes['MuzzleSocket']?.globalTransform.getTranslation();
  vm.Vector3? get ejection =>
      _nodes['EjectionPort']?.globalTransform.getTranslation();
  vm.Vector3? get grip => _nodes['GripR']?.globalTransform.getTranslation();

  void update(WeaponState weapon) {
    for (final entry in _rest.entries) {
      entry.key
        ..position = entry.value.$1
        ..rotation = entry.value.$2;
    }
    _nodes['Magazine']?.visible = true;
    if (!weapon.reloading) {
      if (weapon.flash > 0 && id != 'm24' && id != 'shotgun') {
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
    if (id == 'shotgun') drop = 0;
    if (magazine != null && _rest.containsKey(magazine)) {
      magazine.position =
          _rest[magazine]!.$1 + vm.Vector3(-drop * .16, -drop, 0);
      magazine.rotation =
          _rest[magazine]!.$2 *
          vm.Quaternion.axisAngle(vm.Vector3(0, 0, 1), drop * .3);
      magazine.visible = !(t > .36 && t < .44);
    }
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
    if (id == 'm24') {
      final receiver = _nodes['EjectionPort'];
      final port = receiver != null ? _position(receiver) : restHand;
      final load = math.sin(smooth(.15, .85) * math.pi);
      target = restHand * (1 - load) + port * load;
      target += localOffset(
        vm.Vector3(0, -math.sin(t * math.pi * 4).abs() * .07 * load, 0),
      );
    }
    if (id == 'shotgun') {
      final cycle = math
          .sin(((t - .12) / .68 * 4).clamp(0.0, 4.0) * math.pi)
          .abs();
      target =
          restHand + localOffset(vm.Vector3(-.025, -.20 * cycle, -.12 * reach));
    }
    final s = _position(up), e = _position(fore), w = _position(end);
    final desiredWrist = w + target - restHand;
    final solved = solveArm(
      s,
      desiredWrist,
      s +
          model.globalTransform.transform3(vm.Vector3(-.7, -.9, .2)) -
          model.globalTransform.getTranslation(),
      (e - s).length,
      (w - e).length,
    );
    _turn(up, e - s, solved.elbow - s);
    _turn(
      fore,
      _position(end) - _position(fore),
      solved.wrist - _position(fore),
    );
    final hand = _nodes['Hand_L'];
    if (hand != null && socket != null && hand.parent != null && reach > 0) {
      final desired = _rotation(hand.parent!).inverted() * _rotation(socket);
      final rest = hand.rotation;
      // The authored wrist retains its grip orientation through extraction.
      final blend = reach * .25;
      hand.rotation = vm.Quaternion(
        rest.x * (1 - blend) + desired.x * blend,
        rest.y * (1 - blend) + desired.y * blend,
        rest.z * (1 - blend) + desired.z * blend,
        rest.w * (1 - blend) + desired.w * blend,
      ).normalized();
    }
    control.globalTransform = control.globalTransform.clone()
      ..setTranslation(target);
    final bolt = _nodes['ChargingHandle'] ?? _nodes['Bolt'] ?? _nodes['Slide'];
    if (bolt != null && _rest.containsKey(bolt)) {
      bolt.position =
          _rest[bolt]!.$1 +
          vm.Vector3(0, 0, math.sin(smooth(.80, .92) * math.pi) * .075);
    }
  }
}
