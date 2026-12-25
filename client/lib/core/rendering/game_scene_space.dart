import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart';

/// The simulation and level manifests retain their +Z-forward coordinates.
/// Scene 0.25 renders in right-handed space; conversion happens at this boundary.
abstract final class GameSceneSpace {
  static Matrix4 get reflection => Matrix4.diagonal3Values(1, 1, -1);

  // Reflection is its own inverse, for both positions and directions.
  static Vector3 reflect(Vector3 value) => Vector3(value.x, value.y, -value.z);

  static void configure(Scene scene) {
    scene.root.localTransform = reflection;
    scene.environmentTransform = Matrix3.identity()..setEntry(2, 2, -1);
  }

  /// Restore the pre-0.25 import basis inside simulation-space parents.
  /// The scene root cancels this reflection when rendering authored glTF data.
  static Node imported(Node node) {
    node.localTransform = reflection * node.localTransform;
    return node;
  }

  static PerspectiveCamera camera({
    required Vector3 eye,
    required Vector3 direction,
    required Vector3 up,
    required double fovRadiansY,
  }) => PerspectiveCamera(
    position: reflect(eye),
    target: reflect(eye + direction),
    up: reflect(up),
    fovRadiansY: fovRadiansY,
  );

  /// Viewmodel offsets were authored with local +Z pointing away from the eye.
  static Matrix4 viewmodelTransform(PerspectiveCamera camera) =>
      reflection *
      Node.lookAtTransform(camera.position, camera.target, up: camera.up) *
      reflection;

  static Ray ray(Vector3 origin, Vector3 direction) =>
      Ray.originDirection(reflect(origin), reflect(direction));
}
