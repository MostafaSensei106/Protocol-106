import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_scene/scene.dart';

/// Decorative sea below the bounded training terrace, denser near the shore.
class CoastalWater {
  static const _side = 33;
  final _positions = Float32List(_side * _side * 3);
  final _normals = Float32List(_side * _side * 3);
  final _colors = Float32List(_side * _side * 4);
  MeshGeometry? _geometry;
  double _time = 0, _pending = 0;
  int lastUpdateMicros = 0, peakUpdateMicros = 0;

  Node build(Material material) {
    _write();
    final indices = <int>[];
    for (var row = 0; row < _side - 1; row++) {
      for (var column = 0; column < _side - 1; column++) {
        final a = row * _side + column, b = a + 1, c = a + _side, d = c + 1;
        // X decreases away from the coast, reversing the grid's column axis.
        indices.addAll([a, b, c, b, d, c]);
      }
    }
    _geometry = MeshGeometry.fromArrays(positions: _positions, normals: _normals,
      colors: _colors, indices: indices, storage: GeometryStorage.updatable);
    return Node(name: 'coastal sea', mesh: Mesh(_geometry!, material))
      ..shadowCastingMode = ShadowCastingMode.off
      ..raycastable = false;
  }

  void update(double dt) {
    if (_geometry == null || dt <= 0) return;
    _time += dt;
    _pending += dt;
    if (_pending < 1 / 30) return;
    _pending %= 1 / 30;
    final watch = Stopwatch()..start();
    _write();
    _geometry!..updatePositions(_positions)..updateNormals(_normals)..updateColors(_colors);
    watch.stop();
    lastUpdateMicros = watch.elapsedMicroseconds;
    peakUpdateMicros = math.max(peakUpdateMicros, lastUpdateMicros);
  }

  void _write() {
    for (var row = 0; row < _side; row++) {
      final along = row / (_side - 1) * 2 - 1;
      final z = along.sign * math.pow(along.abs(), 1.8) * 500;
      for (var column = 0; column < _side; column++) {
        final across = column / (_side - 1);
        final x = -23 - across * across * 900;
        final phase = x * .09 + z * .055 + _time * .7;
        final other = z * .21 - _time * 1.2;
        final y = -6.1 + .12 * math.sin(phase) + .035 * math.sin(other);
        final nx = -.0108 * math.cos(phase);
        final nz = -(.0066 * math.cos(phase) + .00735 * math.cos(other));
        final length = math.sqrt(nx * nx + 1 + nz * nz);
        final at = row * _side + column;
        _positions[at * 3] = x;
        _positions[at * 3 + 1] = y;
        _positions[at * 3 + 2] = z.toDouble();
        _normals[at * 3] = nx / length;
        _normals[at * 3 + 1] = 1 / length;
        _normals[at * 3 + 2] = nz / length;
        _colors[at * 4] = math.exp(-math.pow((x + 25) / 4, 2)) * .3;
        _colors[at * 4 + 1] = 1;
        _colors[at * 4 + 2] = 1;
        _colors[at * 4 + 3] = 1;
      }
    }
  }
}
