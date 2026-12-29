import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:vector_math/vector_math.dart';
import 'package:protocol106_client/core/audio/coastal_ambience.dart';
import 'package:protocol106_client/core/rendering/surf_timing.dart';
import 'package:protocol106_client/features/training/game/arena_layout.dart';
import 'package:protocol106_client/features/training/game/breakable_glass.dart';
import 'package:protocol106_client/features/training/game/coastal_breakers.dart';
import 'package:protocol106_client/features/training/game/coastal_landscape.dart';
import 'package:protocol106_client/features/training/game/coastal_waves.dart';

void main() {
  test('Breaking a pane removes collision once and reset restores it', () {
    final arena = ArenaLayout()..boxes.clear();
    final pane = ArenaBox(
      Vector3(0, 2, 4),
      Vector3(2, 2, .08),
      kind: ArenaBoxKind.rangeGlass,
    );
    arena.boxes.add(pane);
    final glass = BreakableGlass();
    expect(glass.breakPane(arena, pane, pane.center, Vector3(0, 0, 1)), isTrue);
    expect(arena.boxes, isEmpty);
    expect(glass.shards, hasLength(24));
    expect(
      glass.breakPane(arena, pane, pane.center, Vector3(0, 0, 1)),
      isFalse,
    );
    for (var i = 0; i < 240; i++) {
      glass.step(1 / 120, arena);
    }
    expect(glass.shards.any((shard) => shard.body.contacts > 0), isTrue);
    expect(glass.shards.every((shard) => shard.body.position.y >= 0), isTrue);
    glass.reset(arena);
    expect(arena.boxes, [pane]);
    expect(glass.shards, isEmpty);
    expect(
      pane.rayDistance(Vector3(0, 2, 0), Vector3(0, 0, 1)),
      closeTo(3.96, 1e-5),
    );
  });
  test(
    'Roof rays use the rendered rotation rather than the conservative bounds',
    () {
      final rotation = Quaternion.axisAngle(Vector3(1, 0, 0), -.32);
      final basis = rotation.asRotationMatrix();
      final pane = ArenaBox(
        Vector3(0, 9, 5),
        Vector3(2, .06, 2),
        rotation: rotation,
        kind: ArenaBoxKind.rangeGlass,
      );
      final normal = basis.transformed(Vector3(0, 1, 0));
      final origin = pane.center + normal * 5;
      expect(pane.rayDistance(origin, -normal), closeTo(4.97, 1e-4));
      expect(
        pane.surfaceNormalAt(pane.center + normal * .03).dot(normal),
        closeTo(1, 1e-4),
      );
    },
  );
  test(
    'Vegetation covers mountain foothills, never the paved training compound',
    () {
      final plants = ArenaLayout().groundCover.plants;
      expect(plants, isNotEmpty);
      expect(
        plants.any(
          (p) =>
              p.position.x.abs() < 3 &&
              p.position.z > -22 &&
              p.position.z < -14,
        ),
        isFalse,
      );
      expect(
        plants.every(
          (p) => p.height > 0 && p.position.x > 24.5 && p.position.y > .4,
        ),
        isTrue,
      );
    },
  );
  test('Shoreline follows the actual bathymetry at sea level', () {
    for (final z in [-60.0, -20.0, 0.0, 40.0, 90.0]) {
      final x = coastalWaterline(z);
      expect(coastalLandHeight(x, z), closeTo(CoastalWaves.level, .01));
    }
    expect(SurfTiming.impact(0, SurfTiming.period * .4), closeTo(1, 1e-6));
    expect(SurfTiming.impact(0, 0), lessThan(.01));
  });
  test(
    'Surf is audible outdoors, sheltered gradually and directionally panned',
    () {
      final outside = CoastalAmbience.mix(Vector3(0, 1.6, -18), 0, 2);
      final indoors = CoastalAmbience.mix(Vector3(0, 1.6, 20), 0, 2);
      expect(outside.surf, greaterThan(.4));
      expect(indoors.surf, lessThan(outside.surf * .4));
      final edgeA = CoastalAmbience.mix(Vector3(0, 1.6, .999), 0, 2);
      final edgeB = CoastalAmbience.mix(Vector3(0, 1.6, 1.001), 0, 2);
      expect(edgeA.surf, closeTo(edgeB.surf, .001));
      expect(
        CoastalAmbience.mix(Vector3.zero(), math.pi, 0).pan,
        greaterThan(0),
      );
      expect(outside.pan, lessThan(0));
    },
  );
}
