import '../physics/kinematic_body.dart';
import 'level_manifest.dart';
import 'level_regions.dart';

void validateLevelClearance(
  LevelManifest level, {
  required double radius,
  required double height,
}) {
  final body = KinematicBody(radius: radius, standingHeight: height);
  final boxes = level.colliders
      .map((box) => CollisionBox(box.center, box.size))
      .toList();
  for (final spawn in level.spawns) {
    final p = spawn.position;
    if (p.x - radius < level.min.x ||
        p.x + radius > level.max.x ||
        p.z - radius < level.min.z ||
        p.z + radius > level.max.z ||
        p.y + height > level.max.y ||
        !body.canOccupy(boxes, height, at: p)) {
      throw FormatException(
        'spawns.${spawn.id}: player has no standing clearance',
      );
    }
  }
  final points = {for (final p in level.metadata.navPoints) p.id: p.position};
  for (final point in level.metadata.navPoints) {
    final p = point.position;
    if ((p.y - level.floorHeight).abs() > 1e-5 ||
        p.x - radius < level.min.x ||
        p.x + radius > level.max.x ||
        p.z - radius < level.min.z ||
        p.z + radius > level.max.z ||
        p.y + height > level.max.y ||
        !body.canOccupy(boxes, height, at: p)) {
      throw FormatException(
        'navigation.${point.id}: expected a clear point on floorHeight',
      );
    }
  }
  for (final link in level.metadata.navLinks) {
    for (final box in level.colliders) {
      if (bodyCrossesLevelVolume(
        points[link.from]!,
        points[link.to]!,
        box.center,
        box.size,
        radius: radius,
        height: height,
      )) {
        throw FormatException(
          'navigation.${link.from}->${link.to}: link crosses collider ${box.id}',
        );
      }
    }
  }
}
