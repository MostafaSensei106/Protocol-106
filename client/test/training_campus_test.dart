import 'package:flutter_test/flutter_test.dart';
import 'package:vector_math/vector_math.dart';

import 'package:protocol106_client/core/physics/kinematic_body.dart';
import 'package:protocol106_client/features/training/game/arena_layout.dart';
import 'package:protocol106_client/features/training/game/facility_layout.dart';
import 'package:protocol106_client/features/training/game/campus_traversal_run.dart';
import 'package:protocol106_client/features/training/game/coastal_landscape.dart';
import 'package:protocol106_client/features/training/game/training_cubit.dart';

void main() {
  test('The default campus contains six connected districts and 24 training targets', () {
    final game = TrainingCubit();
    addTearDown(game.close);
    expect(CampusPlan.areas, hasLength(6));
    expect(game.targets, hasLength(24));
    expect(game.arena.max.x - game.arena.min.x, 132);
    expect(game.arena.max.z - game.arena.min.z, 191);
    for (final target in game.targets) {
      expect(
        target.origin.x,
        inInclusiveRange(game.arena.min.x, game.arena.max.x),
      );
      expect(
        target.origin.z,
        inInclusiveRange(game.arena.min.z, game.arena.max.z),
      );
      expect(
        game.arena.boxes
            .where((box) => box.kind != ArenaBoxKind.rangeGlass)
            .any(
              (box) =>
                  target.origin.x > box.min.x + .05 &&
                  target.origin.x < box.max.x - .05 &&
                  target.origin.y > box.min.y + .05 &&
                  target.origin.y < box.max.y - .05 &&
                  target.origin.z > box.min.z + .05 &&
                  target.origin.z < box.max.z - .05,
            ),
        isFalse,
        reason: 'Target at ${target.origin} is embedded in geometry',
      );
    }
  });
  test('The roads and the west CQB/hangar portals admit a standing player', () {
    final arena = ArenaLayout();
    final body = KinematicBody(radius: .32, standingHeight: 1.75);
    for (final segment in [
      (Vector3(0, .06, -18), Vector3(31, .06, -18)),
      (Vector3(31, .06, -18), Vector3(31, .06, 7)),
      (Vector3(31, .06, 7), Vector3(65, .06, 7)),
      (Vector3(31, .06, -52), Vector3(61, .06, -52)),
      (Vector3(31, .06, 52), Vector3(76, .06, 52)),
    ]) {
      for (var i = 0; i <= 60; i++) {
        final at = segment.$1 + (segment.$2 - segment.$1) * (i / 60);
        expect(
          body.canOccupy(arena.boxes, 1.75, at: at),
          isTrue,
          reason: 'Blocked campus route at $at',
        );
      }
    }
  });
  test('The landscape stays below every campus district and planting stays outside', () {
    final arena = ArenaLayout();
    for (final area in CampusPlan.areas) {
      expect(coastalLandHeight(area.x, area.z), lessThan(0));
    }
    expect(arena.groundCover.plants, isNotEmpty);
    expect(
      arena.groundCover.plants.any(
        (p) => CampusPlan.insideSite(p.position.x, p.position.z),
      ),
      isFalse,
    );
    expect(CampusPlan.areaAt(FacilityLayout.spawn)?.code, 'HQ');
    expect(CampusPlan.enclosure(Vector3(73, 1.6, 10)), greaterThan(.9));
    expect(CampusPlan.enclosure(Vector3(31, 1.6, 52)), 0);
  });
  test('Traversal checkpoints require order and deck height; simulation pause freezes time', () {
    final course = CampusTraversalRun();
    course.step(CampusTraversalRun.start, 1 / 120);
    expect(course.running, isTrue);
    course.step(Vector3(-8, 0, 74), 1);
    expect(course.completed, 0);
    course.step(CampusTraversalRun.checkpoints[2], 1);
    expect(course.completed, 0);
    final before = course.elapsed;
    course.step(Vector3.zero(), 0);
    expect(course.elapsed, before);
    for (final point in CampusTraversalRun.checkpoints) {
      course.step(point, 1);
    }
    expect(course.running, isFalse);
    expect(course.result, isNotNull);
    expect(course.best, course.result);
    course.reset();
    expect(course.completed, 0);
    expect(course.result, isNull);
  });
}
