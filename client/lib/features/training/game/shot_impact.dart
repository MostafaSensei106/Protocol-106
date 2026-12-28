import 'package:vector_math/vector_math.dart';

enum ImpactSurface { stone, metal, wood, glass, rubber, soil }

/// A simulation hit, retained briefly so rendering need not match the tick rate.
final class ShotImpact {
  ShotImpact(
    this.sequence,
    Vector3 position,
    Vector3 normal,
    this.surface, {
    this.leavesMark = true,
  }) : position = position.clone(),
       normal = normal.clone();

  final int sequence;
  final Vector3 position, normal;
  final ImpactSurface surface;
  final bool leavesMark;
}
