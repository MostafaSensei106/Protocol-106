import 'dart:math' as math;

import 'package:vector_math/vector_math.dart' as vm;
import 'package:flutter_scene/scene.dart' show Node;

({vm.Vector3 elbow, vm.Vector3 wrist}) solveArm(
  vm.Vector3 shoulder,
  vm.Vector3 target,
  vm.Vector3 pole,
  double upper,
  double lower,
) {
  var direction = target - shoulder;
  final length = direction.length;
  if (length < 1e-6) {
    direction = vm.Vector3(0, 0, 1);
  } else {
    direction /= length;
  }
  final distance = length.clamp(
    (upper - lower).abs() + 0.0001,
    upper + lower - 0.0001,
  );
  final wrist = shoulder + direction * distance;
  final along =
      (upper * upper - lower * lower + distance * distance) / (2 * distance);
  var bend = pole - shoulder - direction * (pole - shoulder).dot(direction);
  if (bend.length2 < 1e-8) {
    bend =
        vm.Vector3(0, -1, 0) - direction * vm.Vector3(0, -1, 0).dot(direction);
  }
  if (bend.length2 < 1e-8) bend = vm.Vector3(1, 0, 0);
  bend.normalize();
  return (
    elbow:
        shoulder +
        direction * along +
        bend * math.sqrt(math.max(0, upper * upper - along * along)),
    wrist: wrist,
  );
}

vm.Vector3 bonePosition(Node node) => node.globalTransform.getTranslation();
void turnArmBone(Node node, vm.Vector3 from, vm.Vector3 to) {
  if (from.length2 < 1e-8 || to.length2 < 1e-8) return;
  // Convert directions through the complete parent basis, including the
  // importer's reflection. Decomposing world rotations loses that reflection.
  final inverse = vm.Matrix4.inverted(node.parent!.globalTransform);
  final translation = inverse.getTranslation();
  final localFrom = inverse.transform3(from.clone()) - translation;
  final localTo = inverse.transform3(to.clone()) - translation;
  node.rotation =
      vm.Quaternion.fromTwoVectors(localFrom, localTo) * node.rotation;
}

/// Preserve the canonical joint axes and clamp the hand to the arm's reach.
void placeArm({
  required Node upper,
  required Node forearm,
  required Node end,
  required Node control,
  required vm.Vector3 target,
  required vm.Vector3 pole,
}) {
  final s = bonePosition(upper),
      e = bonePosition(forearm),
      w = bonePosition(end);
  final hand = bonePosition(control);
  final offset = w - hand;
  final solved = solveArm(
    s,
    target + offset,
    pole,
    (e - s).length,
    (w - e).length,
  );
  turnArmBone(upper, e - s, solved.elbow - s);
  turnArmBone(
    forearm,
    bonePosition(end) - bonePosition(forearm),
    solved.wrist - bonePosition(forearm),
  );
  control.globalTransform = control.globalTransform.clone()
    ..setTranslation(solved.wrist - offset);
}
