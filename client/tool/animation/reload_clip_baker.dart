import 'dart:convert';
import 'dart:typed_data';

import 'package:protocol106_client/features/training/game/weapon_state.dart';
import 'package:flutter_scene/scene.dart' show Node;
import 'package:protocol106_client/features/training/game/universal_arms_rig.dart';

import 'source_rig.dart';

/// Bake this project's procedural choreography, not third-party motion clips.
/// Pure output makes the committed library reproducible and testable.
Uint8List bakeReloadLibrary() {
  const ids = ['m4a1', 'm1911', 'scarl', 'mp5a5', 'shotgun', 'm24'];
  final rigs = ids.map(sourceRig).toList();
  final arms = UniversalArmsRig(rigs);
  final joints = arms.root
      .getChildByName('FPArms')!
      .skin!
      .joints
      .whereType<Node>()
      .toList();
  final indices = <String, int>{
    for (var i = 0; i < joints.length; i++) joints[i].name: i,
  };
  final nodes = <Map<String, Object?>>[];
  final roots = <int>[];
  for (var i = 0; i < joints.length; i++) {
    final joint = joints[i];
    final children = [
      for (final child in joint.children)
        if (indices.containsKey(child.name)) indices[child.name]!,
    ];
    if (!indices.containsKey(joint.parent?.name)) roots.add(i);
    nodes.add({
      'name': joint.name,
      'translation': joint.position.storage.toList(),
      'rotation': joint.rotation.storage.toList(),
      'scale': joint.scale.storage.toList(),
      if (children.isNotEmpty) 'children': children,
    });
  }
  final binary = BytesBuilder();
  final views = <Map<String, Object>>[];
  final accessors = <Map<String, Object>>[];
  int append(
    List<double> values,
    String type,
    int components, {
    bool time = false,
  }) {
    final floats = ByteData(values.length * 4);
    for (var i = 0; i < values.length; i++) {
      floats.setFloat32(i * 4, values[i], Endian.little);
    }
    final offset = binary.length;
    binary.add(floats.buffer.asUint8List());
    final view = views.length;
    views.add({
      'buffer': 0,
      'byteOffset': offset,
      'byteLength': floats.lengthInBytes,
    });
    accessors.add({
      'bufferView': view,
      'componentType': 5126,
      'count': values.length ~/ components,
      'type': type,
      if (time) 'min': [0],
      if (time) 'max': [1],
    });
    return accessors.length - 1;
  }

  const samples = 33;
  final times = append(
    [for (var i = 0; i < samples; i++) i / (samples - 1)],
    'SCALAR',
    1,
    time: true,
  );
  final animations = <Map<String, Object>>[];
  for (final id in ids) {
    final rig = rigs.firstWhere((rig) => rig.id == id);
    final type = WeaponType.values.firstWhere(
      (type) => type != WeaponType.unarmed && type.model == 'fp_$id',
    );
    final byName = {for (final node in joints) node.name: node};
    final positions = {for (final name in indices.keys) name: <double>[]};
    final rotations = {for (final name in indices.keys) name: <double>[]};
    final scales = {for (final name in indices.keys) name: <double>[]};
    for (var i = 0; i < samples; i++) {
      final progress = i / (samples - 1);
      final weapon = WeaponState()
        ..switchTo(type, rounds: 1)
        ..reloadRemaining = type.reloadSeconds * (1 - progress);
      rig.update(weapon);
      for (final name in indices.keys) {
        final node = byName[name]!;
        positions[name]!.addAll(node.position.storage);
        rotations[name]!.addAll(node.rotation.storage);
        scales[name]!.addAll(node.scale.storage);
      }
    }
    final samplers = <Map<String, Object>>[];
    final channels = <Map<String, Object>>[];
    for (final entry in indices.entries) {
      for (final path in ['translation', 'rotation', 'scale']) {
        final values = switch (path) {
          'translation' => positions[entry.key]!,
          'rotation' => rotations[entry.key]!,
          _ => scales[entry.key]!,
        };
        final output = append(
          values,
          path == 'rotation' ? 'VEC4' : 'VEC3',
          path == 'rotation' ? 4 : 3,
        );
        channels.add({
          'sampler': samplers.length,
          'target': {'node': entry.value, 'path': path},
        });
        samplers.add({
          'input': times,
          'output': output,
          'interpolation': 'LINEAR',
        });
      }
    }
    animations.add({
      'name': 'reload_$id',
      'samplers': samplers,
      'channels': channels,
    });
  }
  final raw = binary.takeBytes();
  final document = {
    'asset': {
      'version': '2.0',
      'generator': 'Protocol 106 reload clip baker v2',
    },
    'scene': 0,
    'scenes': [
      {'nodes': roots},
    ],
    'nodes': nodes,
    'animations': animations,
    'buffers': [
      {'byteLength': raw.length},
    ],
    'bufferViews': views,
    'accessors': accessors,
    'extras': {
      'source': 'Project procedural reload choreography sampled on credited CC-BY-4.0 joint poses.',
      'samplesPerClip': samples,
      'normalizedTime': true,
      'credits': 'assets/resources/licenses/forest-weapons-audio.md',
    },
  };
  final json = utf8.encode(jsonEncode(document));
  final padded = Uint8List((json.length + 3) ~/ 4 * 4)
    ..fillRange(0, (json.length + 3) ~/ 4 * 4, 32)
    ..setRange(0, json.length, json);
  final header = ByteData(20)
    ..setUint32(0, 0x46546c67, Endian.little)
    ..setUint32(4, 2, Endian.little)
    ..setUint32(8, 28 + padded.length + raw.length, Endian.little)
    ..setUint32(12, padded.length, Endian.little)
    ..setUint32(16, 0x4e4f534a, Endian.little);
  final binHeader = ByteData(8)
    ..setUint32(0, raw.length, Endian.little)
    ..setUint32(4, 0x004e4942, Endian.little);
  return (BytesBuilder()
        ..add(header.buffer.asUint8List())
        ..add(padded)
        ..add(binHeader.buffer.asUint8List())
        ..add(raw))
      .takeBytes();
}
