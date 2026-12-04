import 'dart:convert';

import 'package:flutter/services.dart';

import 'level_manifest.dart';
import 'level_glb.dart';
import 'level_lod_source.dart';
import 'level_material_source.dart';

/// Preflights all bundle references before the world changes its gameplay data.
class LevelLoader {
  LevelLoader({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;
  final AssetBundle _bundle;

  Future<LevelManifest> load(String asset) async {
    final level = LevelManifest.fromJson(
      jsonDecode(await _bundle.loadString(asset)),
      manifestAsset: asset,
    );
    for (final reference in level.assets) {
      ByteData bytes;
      try {
        bytes = await _bundle.load(reference);
      } catch (error) {
        throw FormatException(
          'Level ${level.id}: missing asset $reference ($error)',
        );
      }
      if (reference == level.sceneAsset) {
        final source = validateGlb(
          bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
        );
        validateLevelLodSource(source, level.metadata.lodGroups);
        validateLevelMaterialSource(source);
      }
    }
    return level;
  }
}
