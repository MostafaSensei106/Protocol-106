import 'dart:math' as math;

import 'package:vector_math/vector_math.dart';

import '../../../core/physics/ballistic_body.dart';
import 'arena_layout.dart';
import 'terrain_layout.dart';

enum GrenadeType { flash, smoke }

class TrainingGrenade {
  TrainingGrenade(this.id, this.type, Vector3 position, Vector3 velocity)
    : body = BallisticBody(position, velocity);
  final int id;
  final GrenadeType type;
  final BallisticBody body;
  double age = 0;
  bool detonated = false;
  double get fuse => type == GrenadeType.flash ? 1.6 : 2.2;
  double get effectAge => math.max(0, age - fuse);
  bool get expired => effectAge > (type == GrenadeType.flash ? .4 : 12);
  void step(double dt, List<ArenaBox> boxes, TerrainLayout terrain) {
    age += dt;
    if (!detonated) body.step(dt, boxes, floorAt: terrain.height);
    if (age >= fuse) detonated = true;
  }
}

double flashExposure(
  Vector3 eye,
  Vector3 forward,
  Vector3 burst,
  List<ArenaBox> boxes,
) {
  final delta = burst - eye;
  final distance = delta.length;
  if (distance > 22) return 0;
  final direction = distance > .001 ? delta / distance : forward;
  for (final box in boxes) {
    final t = box.rayDistance(eye, direction, limit: distance);
    if (t != null && t < distance - .08) return 0;
  }
  final facing = ((forward.dot(direction) + .3) / 1.3).clamp(.08, 1.0);
  return facing * (1 - distance / 22).clamp(0.0, 1.0);
}
