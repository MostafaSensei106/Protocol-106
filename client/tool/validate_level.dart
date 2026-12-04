import 'dart:convert';
import 'dart:io';

import 'package:protocol106_client/core/levels/level_collision.dart';
import 'package:protocol106_client/core/levels/level_manifest.dart';
import 'package:protocol106_client/core/levels/level_lod_source.dart';
import 'package:protocol106_client/core/levels/level_material_source.dart';
import 'package:protocol106_client/core/levels/level_glb.dart';

export 'package:protocol106_client/core/levels/level_glb.dart' show validateGlb;
import 'package:protocol106_client/features/training/game/player_controller.dart';

/// Checks authored sources; Scene's existing build hook compiles the GLB.
Future<void> validateLevelFile(String path) async {
  final level = LevelManifest.fromJson(
    jsonDecode(await File(path).readAsString()),
    manifestAsset: path,
  );
  validateLevelClearance(
    level,
    radius: PlayerController.radius,
    height: PlayerController.height,
  );
  for (final asset in level.assets) {
    if (!await File(asset).exists()) {
      throw FormatException('Missing asset: $asset');
    }
  }
  final source = validateGlb(await File(level.sceneAsset).readAsBytes());
  validateLevelLodSource(source, level.metadata.lodGroups);
  validateLevelMaterialSource(source);
}

Future<void> main(List<String> args) async {
  if (args.length != 1) {
    stderr.writeln(
      'Usage (from client/): dart run tool/validate_level.dart assets/maps/<id>/level.json',
    );
    exitCode = 64;
    return;
  }
  try {
    await validateLevelFile(args.single);
    stdout.writeln(
      'VALID ${args.single} (manifest, assets, GLB and player clearance)',
    );
  } on Object catch (error) {
    stderr.writeln('INVALID ${args.single}: $error');
    exitCode = 1;
  }
}
