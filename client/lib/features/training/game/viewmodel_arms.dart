import 'dart:math' as math;

import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import 'weapon_state.dart';

({vm.Vector3 elbow, vm.Vector3 wrist}) solveArm(
  vm.Vector3 shoulder,
  vm.Vector3 target,
  vm.Vector3 pole,
  double upper,
  double lower,
) {
  var direction = target - shoulder;
  final length = direction.length;
  if (length < 1e-6) {
    direction = vm.Vector3(0, 0, 1);
  } else {
    direction /= length;
  }
  final distance = length.clamp(
    (upper - lower).abs() + 0.0001,
    upper + lower - 0.0001,
  );
  final wrist = shoulder + direction * distance;
  final along =
      (upper * upper - lower * lower + distance * distance) / (2 * distance);
  var bend = pole - shoulder - direction * (pole - shoulder).dot(direction);
  if (bend.length2 < 1e-8) {
    bend =
        vm.Vector3(0, -1, 0) - direction * vm.Vector3(0, -1, 0).dot(direction);
  }
  if (bend.length2 < 1e-8) bend = vm.Vector3(1, 0, 0);
  bend.normalize();
  return (
    elbow:
        shoulder +
        direction * along +
        bend * math.sqrt(math.max(0, upper * upper - along * along)),
    wrist: wrist,
  );
}

class ViewmodelArms {
  final root = Node(name: 'first person arms');
  final _joints = <String, Node>{};
  final _rest = <String, vm.Quaternion>{};
  final _lengths = <String, (double, double)>{};
  late Node _weaponRig;

  Future<void> load(Node weaponRig) async {
    _weaponRig = weaponRig;
    final model = await loadScene('assets/resources/models/fps_arms.glb');
    root
      ..scale = vm.Vector3.all(0.11)
      ..position = vm.Vector3(-0.16, -0.18, -0.24)
      ..add(model);
    weaponRig.add(root);
    void visit(Node node) {
      node.shadowCastingMode = ShadowCastingMode.off;
      node.raycastable = false;
      _joints[node.name] = node;
      _rest[node.name] = node.rotation;
      for (final child in node.children) {
        visit(child);
      }
    }

    visit(model);
    for (final side in ['r', 'l']) {
      final a = _joints['bicep.$side']!,
          b = _joints['forearm.$side']!,
          c = _joints['wrist.$side']!;
      _lengths[side] = (
        (_position(b) - _position(a)).length,
        (_position(c) - _position(b)).length,
      );
    }
  }

  void update(WeaponType type, double reloadProgress, bool reloading) {
    final reload = reloading ? math.sin(reloadProgress * math.pi) : 0.0;
    for (final entry in _rest.entries) {
      _joints[entry.key]!.rotation = entry.value;
    }
    for (final entry in _joints.entries) {
      if (entry.key.startsWith('finger_')) {
        final index = entry.key.contains('index');
        final curl = entry.key.contains('thumb')
            ? 0.28
            : index
            ? 0.38
            : 0.82;
        entry.value.rotation =
            _rest[entry.key]! *
            vm.Quaternion.axisAngle(vm.Vector3(1, 0, 0), curl);
      }
    }
    _pose('r', vm.Vector3(0.02, -0.115, -0.10), vm.Vector3(0.42, -0.46, -0.2));
    final supportZ = type == WeaponType.pistol
        ? -0.06
        : type == WeaponType.smg
        ? 0.10
        : 0.20;
    _pose(
      'l',
      vm.Vector3(
        -0.045 - reload * 0.10,
        -0.10 - reload * 0.20,
        supportZ - reload * 0.12,
      ),
      vm.Vector3(-0.44, -0.44, -0.12),
    );
  }

  void _pose(String side, vm.Vector3 localTarget, vm.Vector3 localPole) {
    final a = _joints['bicep.$side']!,
        b = _joints['forearm.$side']!,
        c = _joints['wrist.$side']!;
    final target = _weaponRig.globalTransform.transform3(localTarget);
    final pole = _weaponRig.globalTransform.transform3(localPole);
    final lengths = _lengths[side]!;
    final solved = solveArm(_position(a), target, pole, lengths.$1, lengths.$2);
    _turn(a, _position(b) - _position(a), solved.elbow - _position(a));
    _turn(b, _position(c) - _position(b), solved.wrist - _position(b));
  }

  vm.Vector3 _position(Node node) => node.globalTransform.getTranslation();
  vm.Quaternion _rotation(Node node) {
    final q = vm.Quaternion.identity();
    node.globalTransform.decompose(vm.Vector3.zero(), q, vm.Vector3.zero());
    return q;
  }

  void _turn(Node joint, vm.Vector3 from, vm.Vector3 to) {
    if (from.length2 < 1e-8 || to.length2 < 1e-8) return;
    final desired = vm.Quaternion.fromTwoVectors(from, to) * _rotation(joint);
    joint.rotation = joint.parent == null
        ? desired
        : _rotation(joint.parent!).inverted() * desired;
  }
}
