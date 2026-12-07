import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart';

import 'detailed_weapon_rig.dart';

/// One joint hierarchy and live skin binding. Authored mesh/bind variants are
/// selected together: matching bone names alone do not make bind frames equal.
final class UniversalArmsRig {
  UniversalArmsRig(List<DetailedWeaponRig> rigs) {
    if (rigs.isEmpty) throw ArgumentError('At least one rig is required');
    final sources = <String, Node>{};
    for (final rig in rigs) {
      if (sources.containsKey(rig.id)) {
        throw ArgumentError('Duplicate rig ${rig.id}');
      }
      final source = rig.model.getChildByName('FPRig');
      if (source == null || source.parent == null) {
        throw ArgumentError('${rig.id}: missing FPRig');
      }
      final map = _index(source);
      const requiredNames = {
        'FPArms',
        'Hand_L',
        'Hand_R',
        'UpArm_L',
        'Forearm_L',
        'IK_Hand_Cntrl_L',
      };
      if (!map.keys.toSet().containsAll(requiredNames)) {
        throw ArgumentError('${rig.id}: missing required arm joints');
      }
      final mesh = map['FPArms']!;
      final skin = mesh.skin;
      if (skin == null ||
          skin.joints.isEmpty ||
          skin.joints.any((node) => node == null)) {
        throw ArgumentError('${rig.id}: incomplete arms skin');
      }
      if (skin.inverseBindMatrices.length != skin.joints.length) {
        throw ArgumentError(
          '${rig.id}: skin bind matrix count does not match joints',
        );
      }
      final names = skin.joints.map((joint) => joint!.name).toList();
      if (names.toSet().length != names.length) {
        throw ArgumentError('${rig.id}: duplicate skin joints');
      }
      if (sources.isEmpty) {
        root = source;
        _nodes.addAll(map);
        _jointNames.addAll(names);
        _skin = skin;
      } else {
        if (names.length != _jointNames.length ||
            !names.toSet().containsAll(_jointNames) ||
            map.length != _nodes.length ||
            !map.keys.toSet().containsAll(_nodes.keys)) {
          throw ArgumentError('${rig.id}: incompatible arms topology');
        }
        for (final name in _nodes.keys) {
          if (name != root.name &&
              map[name]!.parent?.name != _nodes[name]!.parent?.name) {
            throw ArgumentError('${rig.id}: incompatible parent of $name');
          }
        }
      }
      sources[rig.id] = source;
      _poses[rig.id] = {
        for (final entry in map.entries)
          entry.key: entry.value.localTransform.clone(),
      };
      _parents[rig.id] = source.parent!;
      _meshes[rig.id] = mesh.mesh;
      _jointOrders[rig.id] = names;
      _bindings[rig.id] = skin.inverseBindMatrices
          .map((matrix) => matrix.clone())
          .toList();
    }
    // Validate every variant before detaching authored content.
    for (final source in sources.values) {
      source.parent!.remove(source);
    }
    for (final rig in rigs) {
      rig.bindSharedArms(_nodes, () => prepare(rig.id), _jointNames);
    }
    leftWrist = Node(name: 'LeftWristSocket');
    _nodes['Hand_L']!.add(leftWrist);
    for (final mesh in _meshes.values.whereType<Mesh>()) {
      for (final primitive in mesh.primitives) {
        final material = primitive.material;
        if (material is PhysicallyBasedMaterial) {
          material
            ..baseColorFactor = Vector4(.78, .85, .65, 1)
            ..metallicFactor = 0
            ..roughnessFactor = .82;
        }
      }
    }
    prepare(rigs.first.id);
  }
  late final Node root, leftWrist;
  late final Skin _skin;
  final _nodes = <String, Node>{};
  final _jointNames = <String>{};
  final _poses = <String, Map<String, Matrix4>>{};
  final _parents = <String, Node>{};
  final _meshes = <String, Mesh?>{};
  final _jointOrders = <String, List<String>>{};
  final _bindings = <String, List<Matrix4>>{};
  String? _active;
  String? get activeWeapon => _active;
  int get jointCount => _jointNames.length;

  static Map<String, Node> _index(Node root) {
    final result = <String, Node>{};
    void visit(Node node) {
      if (result.containsKey(node.name)) {
        throw ArgumentError('Duplicate bone ${node.name}');
      }
      result[node.name] = node;
      for (final child in node.children) {
        visit(child);
      }
    }

    visit(root);
    return result;
  }

  void prepare(String id) {
    final pose = _poses[id], parent = _parents[id];
    if (pose == null || parent == null) {
      throw ArgumentError('Unknown arms pose $id');
    }
    if (_active != id) {
      root.parent?.remove(root);
      parent.add(root);
      _nodes['FPArms']!.mesh = _meshes[id];
      _skin.joints
        ..clear()
        ..addAll(_jointOrders[id]!.map((name) => _nodes[name]!));
      _skin.inverseBindMatrices
        ..clear()
        ..addAll(_bindings[id]!);
      _nodes['FPArms']!.skin = _skin;
      _active = id;
    }
    for (final entry in pose.entries) {
      _nodes[entry.key]!.mutateLocalTransform(
        (matrix) => matrix.setFrom(entry.value),
      );
    }
  }
}
