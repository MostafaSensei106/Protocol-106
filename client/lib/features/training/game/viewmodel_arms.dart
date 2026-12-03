import 'dart:math' as math;

import 'package:vector_math/vector_math.dart' as vm;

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
