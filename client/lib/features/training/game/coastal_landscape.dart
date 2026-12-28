import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

double _smooth(double value) {
  final t = value.clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// Continuous land joins the facility's foundation, hills and submerged coast.
/// Its authored top stays below the playable rectangle's collision floor.
double coastalLandHeight(double x, double z) {
  final edge = -29 + math.sin(z * .028) * 5 + math.sin(z * .083) * 1.7;
  final inland = _smooth((x - edge + 8) / 12);
  double hill(double cx, double cz, double height, double width) =>
      height *
      math.exp(-((x - cx) * (x - cx) + (z - cz) * (z - cz)) / (width * width));
  final hills =
      hill(95, 55, 35, 58) + hill(22, 120, 29, 45) + hill(150, -88, 24, 65);
  final noise =
      (math.sin(x * .077 + z * .021) * 1.8 + math.sin(x * .14 - z * .09) * .6);
  final dx = math.max(0.0, x.abs() - 23.5);
  final dz = math.max(0.0, (z - 8.5).abs() - 36.5);
  final away = _smooth(math.sqrt(dx * dx + dz * dz) / 18);
  final land = -1.1 + away * (hills + noise);
  return -12 * (1 - inland) + land * inland;
}

Node buildCoastalLandscape(Material rock) {
  const columns = 81, rows = 101;
  final positions = Float32List(columns * rows * 3);
  final normals = Float32List(columns * rows * 3);
  final uv = Float32List(columns * rows * 2);
  final tangents = Float32List(columns * rows * 4);
  final indices = <int>[];
  for (var row = 0; row < rows; row++) {
    for (var col = 0; col < columns; col++) {
      final x = -90 + col * 4.0, z = -160 + row * 4.0;
      final index = row * columns + col;
      final normal = vm.Vector3(
        coastalLandHeight(x - .25, z) - coastalLandHeight(x + .25, z),
        .5,
        coastalLandHeight(x, z - .25) - coastalLandHeight(x, z + .25),
      ).normalized();
      final tangent = vm.Vector3(normal.y, -normal.x, 0).normalized();
      positions.setAll(index * 3, [x, coastalLandHeight(x, z), z]);
      normals.setAll(index * 3, [normal.x, normal.y, normal.z]);
      uv.setAll(index * 2, [x / 6, z / 6]);
      tangents.setAll(index * 4, [tangent.x, tangent.y, tangent.z, -1]);
      if (row < rows - 1 && col < columns - 1) {
        final a = index, b = a + 1, c = a + columns, d = c + 1;
        indices.addAll([a, c, b, b, c, d]);
      }
    }
  }
  return Node(
      name: 'continuous coastal headland',
      mesh: Mesh(
        MeshGeometry.fromArrays(
          positions: positions,
          normals: normals,
          texCoords: uv,
          tangents: tangents,
          indices: indices,
        ),
        rock,
      ),
    )
    ..shadowStatic = true
    ..raycastable = false;
}
