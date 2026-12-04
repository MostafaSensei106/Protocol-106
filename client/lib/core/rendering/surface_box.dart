import 'dart:typed_data';

import 'package:vector_math/vector_math.dart';

typedef SurfaceBoxData = ({
  Float32List positions,
  Float32List normals,
  Float32List texCoords,
  Float32List tangents,
  List<int> indices,
});

/// UV density stays constant on every face, including long, thin cover walls.
SurfaceBoxData buildSurfaceBox(Vector3 size, {double tileMeters = 2}) {
  if (!tileMeters.isFinite ||
      tileMeters <= 0 ||
      [size.x, size.y, size.z].any((v) => !v.isFinite || v <= 0)) {
    throw ArgumentError(
      'Surface box dimensions and tileMeters must be finite and positive',
    );
  }
  final faces = <(Vector3, List<List<double>>)>[
    (
      Vector3(1, 0, 0),
      [
        [1, -1, -1],
        [1, 1, -1],
        [1, 1, 1],
        [1, -1, 1],
      ],
    ),
    (
      Vector3(-1, 0, 0),
      [
        [-1, -1, 1],
        [-1, 1, 1],
        [-1, 1, -1],
        [-1, -1, -1],
      ],
    ),
    (
      Vector3(0, 1, 0),
      [
        [-1, 1, -1],
        [-1, 1, 1],
        [1, 1, 1],
        [1, 1, -1],
      ],
    ),
    (
      Vector3(0, -1, 0),
      [
        [-1, -1, 1],
        [-1, -1, -1],
        [1, -1, -1],
        [1, -1, 1],
      ],
    ),
    (
      Vector3(0, 0, 1),
      [
        [-1, -1, 1],
        [1, -1, 1],
        [1, 1, 1],
        [-1, 1, 1],
      ],
    ),
    (
      Vector3(0, 0, -1),
      [
        [1, -1, -1],
        [-1, -1, -1],
        [-1, 1, -1],
        [1, 1, -1],
      ],
    ),
  ];
  final positions = <double>[],
      normals = <double>[],
      uv = <double>[],
      tangents = <double>[];
  final indices = <int>[];
  for (final (normal, corners) in faces) {
    final vertices = [
      for (final p in corners)
        Vector3(p[0] * size.x / 2, p[1] * size.y / 2, p[2] * size.z / 2),
    ];
    final edgeU = vertices[1] - vertices[0], edgeV = vertices[3] - vertices[0];
    final tangent = edgeU.normalized();
    final sign = normal.cross(tangent).dot(-edgeV) < 0 ? -1.0 : 1.0;
    final u = edgeU.length / tileMeters, v = edgeV.length / tileMeters;
    final base = positions.length ~/ 3;
    for (final p in vertices) {
      positions.addAll([p.x, p.y, p.z]);
      normals.addAll([normal.x, normal.y, normal.z]);
      tangents.addAll([tangent.x, tangent.y, tangent.z, sign]);
    }
    uv.addAll([0, v, u, v, u, 0, 0, 0]);
    indices.addAll([base, base + 1, base + 2, base, base + 2, base + 3]);
  }
  return (
    positions: Float32List.fromList(positions),
    normals: Float32List.fromList(normals),
    texCoords: Float32List.fromList(uv),
    tangents: Float32List.fromList(tangents),
    indices: indices,
  );
}
