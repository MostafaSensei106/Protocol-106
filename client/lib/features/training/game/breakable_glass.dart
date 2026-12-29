import 'dart:math' as math;

import 'package:vector_math/vector_math.dart';

import '../../../core/physics/dropped_weapon_body.dart';
import 'arena_layout.dart';

class GlassShard {
  GlassShard(this.id, this.body, this.scale);
  final int id;
  final DroppedWeaponBody body;
  final Vector3 scale;
  double age = 0;
  bool sounded = false;
  double neighborAge = 1;
  final neighbors = <ArenaBox>[];
}

/// Pane removal is authoritative; loose fragments are bounded cosmetic props.
class BreakableGlass {
  static const maxShards = 192;
  final broken = <ArenaBox>{};
  final shards = <GlassShard>[];
  int revision = 0, _id = 0;
  double _soundCooldown = 0;

  bool breakPane(
    ArenaLayout arena,
    ArenaBox pane,
    Vector3 hit,
    Vector3 impulse,
  ) {
    if (pane.kind != ArenaBoxKind.rangeGlass || !arena.boxes.remove(pane)) {
      return false;
    }
    broken.add(pane);
    revision++;
    for (final shard in shards) {
      shard.neighborAge = 1;
    }
    final random = math.Random(++_id * 106);
    final size = pane.localSize;
    final thin = size.x < size.y && size.x < size.z
        ? 0
        : size.y < size.z
        ? 1
        : 2;
    final axes = [0, 1, 2]..remove(thin);
    final u = Vector3.zero()..[axes[0]] = 1;
    final v = Vector3.zero()..[axes[1]] = 1;
    final normal = u.cross(v);
    final orient =
        (pane.rotation ?? Quaternion.identity()) *
        Quaternion.fromRotation(Matrix3.columns(u, v, normal));
    for (var row = 0; row < 4; row++) {
      for (var col = 0; col < 6; col++) {
        final local = Vector3.zero()
          ..[axes[0]] = ((col + .5) / 6 - .5) * size[axes[0]]
          ..[axes[1]] = ((row + .5) / 4 - .5) * size[axes[1]];
        final position =
            pane.center +
            (pane.rotation?.asRotationMatrix().transformed(local) ?? local);
        final radial = position - hit;
        if (radial.length2 > .0001) radial.normalize();
        final scale = Vector3(
          size[axes[0]] / 6 * .95,
          size[axes[1]] / 4 * .95,
          .008,
        );
        final rotation =
            orient *
            Quaternion.axisAngle(
              Vector3(0, 0, 1),
              (random.nextDouble() - .5) * .8,
            );
        final velocity =
            impulse.normalized() * (2 + random.nextDouble() * 3) +
            radial * 1.2 +
            Vector3(
              random.nextDouble() - .5,
              .5 + random.nextDouble(),
              random.nextDouble() - .5,
            );
        if (shards.length == maxShards) shards.removeAt(0);
        shards.add(
          GlassShard(
            ++_id,
            DroppedWeaponBody(
              position,
              velocity,
              rotation,
              Vector3(
                random.nextDouble() * 8 - 4,
                random.nextDouble() * 8 - 4,
                random.nextDouble() * 8 - 4,
              ),
              halfExtents: scale * .5,
            ),
            scale,
          ),
        );
      }
    }
    return true;
  }

  void step(double dt, ArenaLayout arena, {void Function(Vector3)? onTinkle}) {
    _soundCooldown = math.max(0, _soundCooldown - dt);
    for (final shard in shards) {
      shard.age += dt;
      shard.neighborAge += dt;
      if (shard.neighborAge >= .08) {
        shard.neighborAge = 0;
        final position = shard.body.position;
        final margin = 2 + shard.body.velocity.length * .1;
        shard.neighbors
          ..clear()
          ..addAll(
            arena.boxes.where(
              (box) =>
                  (position.x - box.center.x).abs() <
                      box.size.x * .5 + margin &&
                  (position.y - box.center.y).abs() <
                      box.size.y * .5 + margin &&
                  (position.z - box.center.z).abs() < box.size.z * .5 + margin,
            ),
          );
      }
      final before = shard.body.contacts;
      shard.body.step(
        dt,
        shard.neighbors,
        floorAt: arena.terrain.height,
        min: Vector3(-150, -20, -180),
        max: Vector3(200, 100, 220),
      );
      if (shard.body.contacts > before && !shard.sounded) {
        shard.sounded = true;
        if (_soundCooldown <= 0) {
          onTinkle?.call(shard.body.position);
          _soundCooldown = .16;
        }
      }
    }
    shards.removeWhere((shard) => shard.age > 12);
  }

  void reset(ArenaLayout arena) {
    arena.boxes.addAll(broken);
    broken.clear();
    shards.clear();
    _soundCooldown = 0;
    revision++;
  }
}
