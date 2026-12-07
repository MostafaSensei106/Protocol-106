import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:protocol106_client/core/levels/level_glb.dart';
import 'package:protocol106_client/core/levels/level_manifest.dart';
import 'package:protocol106_client/core/levels/level_collision.dart';
import 'package:protocol106_client/features/training/game/training_cubit.dart';
import 'package:protocol106_client/features/training/game/player_controller.dart';
import 'package:protocol106_client/game/session/game_launch.dart';

void main() {
  for (final map in GameMap.catalog.where((map) => map.downloaded)) {
    test(
      '${map.name} has valid geometry, clear spawns, real buy zones and bounded static batches',
      () {
        final definition = LevelManifest.fromJson(
          jsonDecode(File(map.manifest).readAsStringSync()),
          manifestAsset: map.manifest,
        );
        validateLevelClearance(
          definition,
          radius: PlayerController.radius,
          height: PlayerController.height,
        );
        final gltf = validateGlb(File(definition.sceneAsset).readAsBytesSync());
        expect((gltf['meshes'] as List).length, 1);
        expect(
          (gltf['meshes'][0]['primitives'] as List).length,
          lessThanOrEqualTo(16),
        );
        expect(gltf['animations'], isNull);
        expect(jsonEncode(gltf), isNot(contains('olive-tree')));
        expect(jsonEncode(gltf), isNot(contains('operator-standing')));
        final game = TrainingCubit()
          ..configureLevel(definition)
          ..startTacticalRange()
          ..start();
        addTearDown(game.close);
        expect(game.inBuyZone, isTrue);
        expect(game.targets.length, 6);
        expect(game.buy('map-flash', 'flash').applied, isTrue);
        expect(game.state.money, 600);
        expect(
          game.player.body.canOccupy(game.arena.boxes, game.player.bodyHeight),
          isTrue,
        );
        for (var i = 0; i < 180; i++) {
          game.advance(1 / 60);
        }
        expect(
          game.player.body.canOccupy(game.arena.boxes, game.player.bodyHeight),
          isTrue,
        );
      },
    );
  }
}
