import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:protocol106_client/features/training/game/terrain_layout.dart';
import 'package:protocol106_client/features/training/game/terrain_surfaces.dart';

void main() {
  test(
    'World masks are normalized and blend trails, range, slopes and riverbanks',
    () {
      final terrain = TerrainLayout();
      for (var z = -66.0; z <= 66; z += 1.5) {
        for (var x = -66.0; x <= 66; x += 1.5) {
          final w = terrainWeights(terrain, x, z);
          for (final value in [w.ground, w.stone, w.soil]) {
            expect(value.isFinite, isTrue);
            expect(value, inInclusiveRange(0, 1));
          }
          expect(w.ground + w.stone + w.soil, closeTo(1, 1e-10));
        }
      }
      expect(terrainWeights(terrain, 0, 10).stone, greaterThan(.85));
      expect(terrainWeights(terrain, -17, -4).soil, greaterThan(.7));
      expect(
        terrainWeights(terrain, terrain.riverX(10) + 3.5, 10).soil,
        greaterThan(.4),
      );
      final left = terrainWeights(terrain, -16.5 - .00001, 10);
      final right = terrainWeights(terrain, -16.5 + .00001, 10);
      expect((left.soil - right.soil).abs(), lessThan(.0001));
    },
  );

  test(
    'Removed tree source assets and import tools cannot re-enter the bundle',
    () {
      for (final folder in [
        'assets',
        'third_party/sources',
        'flutter_scene_generated',
      ]) {
        final forbidden = Directory(folder)
            .listSync(recursive: true)
            .whereType<File>()
            .where(
              (file) =>
                  RegExp(r'tree_small_02|tree_impostor|pine_tree_01')
                      .hasMatch(file.path),
            );
        expect(forbidden, isEmpty, reason: folder);
      }
      for (final script in [
        'tool/bake_tree_impostor.py',
        'tool/prepare_tree_lod.py',
      ]) {
        expect(File(script).existsSync(), isFalse);
      }
    },
  );
}
