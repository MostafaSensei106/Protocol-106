import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_scene/scene.dart';
// Version-matched pure importer: the source IBMs use EXT_meshopt compression.
import 'package:scene3d/src/importer/gltf.dart' as gltf_data;
import 'package:vector_math/vector_math.dart';
import 'package:protocol106_client/features/training/game/detailed_weapon_rig.dart';
import 'package:protocol106_client/core/rendering/game_scene_space.dart';

// Bone-only loader for the offline baker. Runtime geometry remains in GLB/Scene.
DetailedWeaponRig sourceRig(String id) {
  final bytes = File('assets/resources/models/fp_$id.glb').readAsBytesSync();
  final size = ByteData.sublistView(bytes).getUint32(12, Endian.little);
  final gltf = jsonDecode(utf8.decode(bytes.sublist(20, 20 + size))) as Map;
  final container = gltf_data.parseGlb(bytes);
  final decoded = gltf_data.decodeMeshoptBufferViews(
    gltf_data.parseGltfJson(container.json),
    container.binaryChunk,
  );

  Vector3 vector(dynamic values, Vector3 fallback) => values == null
      ? fallback
      : Vector3(
          (values[0] as num).toDouble(),
          (values[1] as num).toDouble(),
          (values[2] as num).toDouble(),
        );
  final nodes = <Node>[];
  for (final raw in gltf['nodes'] as List) {
    final q = raw['rotation'] as List?;
    nodes.add(
      Node(
        name: raw['name'] as String,
        localTransform: raw['matrix'] != null
            ? Matrix4.fromList(
                (raw['matrix'] as List)
                    .cast<num>()
                    .map((v) => v.toDouble())
                    .toList(),
              )
            : Matrix4.compose(
                vector(raw['translation'], Vector3.zero()),
                q == null
                    ? Quaternion.identity()
                    : Quaternion(
                        (q[0] as num).toDouble(),
                        (q[1] as num).toDouble(),
                        (q[2] as num).toDouble(),
                        (q[3] as num).toDouble(),
                      ),
                vector(raw['scale'], Vector3.all(1)),
              ),
      ),
    );
  }
  final rawNodes = gltf['nodes'] as List;
  for (var i = 0; i < nodes.length; i++) {
    for (final child in rawNodes[i]['children'] as List? ?? []) {
      nodes[i].add(nodes[child as int]);
    }
    if (rawNodes[i]['skin'] != null) {
      nodes[i].skin = Skin()
        ..joints.addAll(
          (gltf['skins'][rawNodes[i]['skin']]['joints'] as List).map(
            (j) => nodes[j as int],
          ),
        );
      final sourceSkin = gltf['skins'][rawNodes[i]['skin']];
      final accessor =
          decoded.doc.accessors[sourceSkin['inverseBindMatrices'] as int];
      final values = gltf_data.readAccessorAsFloat32(
        accessor,
        decoded.doc.bufferViews,
        decoded.bufferData,
      );
      for (var joint = 0; joint < accessor.count; joint++) {
        nodes[i].skin!.inverseBindMatrices.add(
          Matrix4.fromList(values.sublist(joint * 16, (joint + 1) * 16)),
        );
      }
    }
  }
  final root = GameSceneSpace.imported(Node(name: 'root'));
  for (final i in gltf['scenes'][0]['nodes'] as List) {
    root.add(nodes[i as int]);
  }
  final profile =
      (jsonDecode(
            File('assets/resources/detailed_weapons.json').readAsStringSync(),
          ) as List).firstWhere((item) => item['id'] == id)['profile']
          as Map<String, dynamic>;
  return DetailedWeaponRig(root, id, profile);
}
