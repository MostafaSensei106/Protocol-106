import 'dart:math' as math;

import 'package:vector_math/vector_math.dart';

enum PoseLayerKind {
  locomotion,
  procedural,
  reload,
  feedback,
  equip,
  traversal,
  obstruction,
}

final class PoseLayer {
  PoseLayer(this.kind, {Vector3? offset, Quaternion? rotation})
    : offset = offset?.clone() ?? Vector3.zero(),
      rotation = rotation?.clone() ?? Quaternion.identity();
  final PoseLayerKind kind;
  final Vector3 offset;
  final Quaternion rotation;
}

final class ViewmodelPose {
  ViewmodelPose(this.position, this.rotation);
  final Vector3 position;
  final Quaternion rotation;
}

/// Offsets use view-rig space; rotations compose in the declared layer order.
/// Imported roots/scales belong to the rig and are never rebuilt here.
ViewmodelPose composeViewmodelPose({
  required Vector3 hip,
  required Vector3 aim,
  required Quaternion hipRotation,
  required double ads,
  required List<PoseLayer> layers,
}) {
  final blend = ads.clamp(0.0, 1.0);
  final position = hip * (1 - blend) + aim * blend;
  var rotation = shortestRotationBlend(
    hipRotation,
    Quaternion.identity(),
    blend,
  );
  final seen = <PoseLayerKind>{};
  for (final layer in layers) {
    if (!seen.add(layer.kind)) {
      throw ArgumentError('Duplicate pose layer: ${layer.kind.name}');
    }
    position.add(layer.offset);
    rotation = (rotation * layer.rotation).normalized();
  }
  return ViewmodelPose(position, rotation);
}

/// Normalized shortest-arc blend, including opposite representations of a pose.
Quaternion shortestRotationBlend(
  Quaternion from,
  Quaternion to,
  double weight,
) {
  final a = from.normalized(), b = to.normalized();
  final sign = a.x * b.x + a.y * b.y + a.z * b.z + a.w * b.w < 0 ? -1.0 : 1.0;
  final t = weight.clamp(0.0, 1.0);
  return Quaternion(
    a.x * (1 - t) + b.x * sign * t,
    a.y * (1 - t) + b.y * sign * t,
    a.z * (1 - t) + b.z * sign * t,
    a.w * (1 - t) + b.w * sign * t,
  ).normalized();
}

Vector3 breathingOffset(
  double seconds, {
  required double motionScale,
  required double ads,
  required double movementWeight,
  required double amplitude,
}) {
  final amount =
      motionScale.clamp(0.0, 1.0) *
      amplitude *
      (1 - ads.clamp(0.0, 1.0)) *
      (1 - movementWeight.clamp(0.0, 1.0));
  return Vector3(
    math.sin(seconds * 1.7) * amount * .35,
    math.sin(seconds * 2.1) * amount,
    0,
  );
}
