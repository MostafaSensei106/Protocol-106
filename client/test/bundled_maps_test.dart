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
      '${map.name} has valid geometry and clear player spawns',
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
        final meshes = gltf['meshes'] as List;
        expect(meshes, isNotEmpty);
        expect(
          meshes.fold<int>(
            0,
            (total, mesh) => total + (mesh['primitives'] as List).length,
          ),
          lessThanOrEqualTo(64),
        );
        expect(gltf['animations'], isNull);
        expect(jsonEncode(gltf), isNot(contains('olive-tree')));
        expect(jsonEncode(gltf), isNot(contains('operator-standing')));
        final game = TrainingCubit()..configureLevel(definition);
        if (definition.buyZones.isNotEmpty && definition.targets.length >= 6) {
          game.startTacticalRange();
        }
        game.start();
        addTearDown(game.close);
        if (definition.buyZones.isNotEmpty && definition.targets.length >= 6) {
          expect(game.inBuyZone, isTrue);
          expect(game.targets.length, 6);
          expect(game.buy('map-flash', 'flash').applied, isTrue);
          expect(game.state.money, 600);
        }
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
