import 'dart:math' as math;

import 'package:vector_math/vector_math.dart';

/// The rendered grid and collision sampler use exactly the same triangles.
class TerrainLayout {
  TerrainLayout() : _flatHeight = null;
  TerrainLayout.flat(double height) : _flatHeight = height;
  final double? _flatHeight;
  static const extent = 66.0, spacing = 1.5;
  double riverX(double z) => 25 + math.sin(z * .09) * 3;
  double _smooth(double v) {
    final t = v.clamp(0.0, 1.0);
    return t * t * (3 - 2 * t);
  }

  double _raw(double x, double z) {
    double hill(double a, double b, double height, double width) =>
        height *
        math.exp(-((x - a) * (x - a) + (z - b) * (z - b)) / (width * width));
    var h =
        hill(-31, 19, 7.5, 17) + hill(39, -22, 8, 20) + hill(-34, -37, 5, 16);
    h +=
        .65 * math.sin(x * .13) * math.sin(z * .17) +
        .3 * math.sin(x * .34 + z * .23);
    final clearing = _smooth((x.abs() - 11) / 8);
    h *= clearing;
    final river = (x - riverX(z)).abs();
    h = h * (1 - _smooth((6 - river) / 3)) - .85 * _smooth((4 - river) / 2);
    // Small level foundations make the cabins usable without floating walls.
    for (final site in [(-23.0, -7.0, 1.0), (-25.0, 26.0, 4.0)]) {
      final distance = math.sqrt(
        (x - site.$1) * (x - site.$1) + (z - site.$2) * (z - site.$2),
      );
      final blend = 1 - _smooth((distance - 4.5) / 3);
      h = h * (1 - blend) + site.$3 * blend;
    }
    return h;
  }

  double height(double x, double z) {
    if (_flatHeight case final height?) return height;
    final gx = (x + extent) / spacing, gz = (z + extent) / spacing;
    final ix = gx.floor(), iz = gz.floor(), u = gx - ix, v = gz - iz;
    final px = ix * spacing - extent, pz = iz * spacing - extent;
    final a = _raw(px, pz),
        b = _raw(px + spacing, pz),
        c = _raw(px, pz + spacing),
        d = _raw(px + spacing, pz + spacing);
    return u + v <= 1
        ? a + (b - a) * u + (c - a) * v
        : d + (c - d) * (1 - u) + (b - d) * (1 - v);
  }

  /// Exact normal of the same triangle sampled by height(), including flats.
  Vector3 normal(double x, double z) {
    if (_flatHeight != null) return Vector3(0, 1, 0);
    final gx = (x + extent) / spacing, gz = (z + extent) / spacing;
    final ix = gx.floor(), iz = gz.floor();
    final px = ix * spacing - extent, pz = iz * spacing - extent;
    final a = _raw(px, pz), b = _raw(px + spacing, pz);
    final c = _raw(px, pz + spacing), d = _raw(px + spacing, pz + spacing);
    final first = gx - ix + gz - iz <= 1;
    return Vector3(
      -(first ? b - a : d - c) / spacing,
      1,
      -(first ? c - a : d - b) / spacing,
    ).normalized();
  }

  double vertexHeight(double x, double z) => _flatHeight ?? _raw(x, z);
}
