import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart';

/// Hidden instances and inactive detail levels do not cast shadows.
class VisibleInstance {
  VisibleInstance({required this.root, required this.levels}) {
    final bounds = levels.first.combinedWorldBounds!;
    center = (bounds.min + bounds.max) * .5;
    radius = (bounds.max - bounds.min).length * .5;
    _meshes = [for (final level in levels) level.meshNodes.toList()];
    for (final meshes in _meshes) {
      for (final node in meshes) {
        node.raycastable = false;
        node.frustumCulled = true;
        node.shadowCastingMode = ShadowCastingMode.off;
      }
    }
    setLevel(-1);
  }
  final Node root;
  final List<Node> levels;
  late final Vector3 center;
  late final double radius;
  late final List<List<Node>> _meshes;
  int level = -2;
  bool _shadow = false;

  void setLevel(int next, {bool shadow = false}) {
    if (next == level && shadow == _shadow) return;
    level = next;
    _shadow = shadow;
    root.visible = next >= 0;
    for (var i = 0; i < levels.length; i++) {
      levels[i].visible = i == next;
      for (final mesh in _meshes[i]) {
        mesh.shadowCastingMode = shadow && i == next
            ? ShadowCastingMode.on
            : ShadowCastingMode.off;
      }
    }
  }
}
