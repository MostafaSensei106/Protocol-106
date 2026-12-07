import 'dart:math' as math;

import 'package:vector_math/vector_math.dart';

/// Conservative sphere/frustum tests in the renderer's +Z-forward convention.
/// A sphere touching an edge stays visible, preventing edge pop.
class ViewVisibility {
  ViewVisibility({
    required this.eye,
    required Vector3 forward,
    required Vector3 up,
    required double verticalFov,
    required double aspect,
    this.near = .05,
  }) {
    _forward = forward.normalized();
    _right = up.cross(_forward).normalized();
    _up = _forward.cross(_right).normalized();
    final v = math.tan(verticalFov / 2);
    final h = v * aspect;
    _cosV = 1 / math.sqrt(1 + v * v);
    _sinV = v * _cosV;
    _cosH = 1 / math.sqrt(1 + h * h);
    _sinH = h * _cosH;
  }
  final Vector3 eye;
  final double near;
  late final Vector3 _forward, _right, _up;
  late final double _cosV, _sinV, _cosH, _sinH;

  bool containsSphere(
    Vector3 center,
    double radius, {
    required double distance,
  }) {
    final delta = center - eye;
    if (delta.length2 > (distance + radius) * (distance + radius)) return false;
    final z = delta.dot(_forward);
    if (z + radius < near) return false;
    if (delta.dot(_right).abs() * _cosH - z * _sinH > radius) return false;
    if (delta.dot(_up).abs() * _cosV - z * _sinV > radius) return false;
    return true;
  }
}
