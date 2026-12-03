import 'dart:math' as math;

import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart';

/// Only one tree variant is visible in every pass, including depth and shadows.
class VisibleInstance {
  VisibleInstance({
    required this.root,
    required this.levels,
    required this.grass,
    required this.yaw,
    this.estimatedTriangles = const [207926, 51981, 2],
    this.impostorFrames = const [],
  }) {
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
  final bool grass;
  final double yaw;
  final List<int> estimatedTriangles;
  final List<Material> impostorFrames;
  int _impostorFrame = -1;
  double _lastAngle = double.nan;
  late final Vector3 center;
  late final double radius;
  late final List<List<Node>> _meshes;
  int level = -2;
  bool _shadow = false;

  void faceCamera(double angle) {
    final localAngle = angle - yaw;
    if (_lastAngle.isNaN || (localAngle - _lastAngle).abs() > .001) {
      _lastAngle = localAngle;
      levels[2].rotation = Quaternion.axisAngle(Vector3(0, 1, 0), localAngle);
    }
    if (impostorFrames.isEmpty) return;
    final index =
        ((math.pi - localAngle) / (math.pi * .5)).round() %
        impostorFrames.length;
    if (index != _impostorFrame) {
      _impostorFrame = index;
      _meshes[2].first.mesh!.primitives.first.material = impostorFrames[index];
    }
  }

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
