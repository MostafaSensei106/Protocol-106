import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import 'coastal_waves.dart';

/// Decorative sea below the bounded training terrace, denser near the shore.
class CoastalWater {
  static const _side = 65;
  FmatMaterial? _material;
  final _buoys = <Node>[];
  final _buoyVelocities = <double>[];
  final _positions = Float32List(_side * _side * 3);
  final _normals = Float32List(_side * _side * 3);
  final _colors = Float32List(_side * _side * 4);
  MeshGeometry? _geometry;
  double _time = 0, _pending = 0;
  int lastUpdateMicros = 0, peakUpdateMicros = 0;

  Node build(FmatMaterial material) {
    _material = material;
    _write();
    final indices = <int>[];
    for (var row = 0; row < _side - 1; row++) {
      for (var column = 0; column < _side - 1; column++) {
        final a = row * _side + column, b = a + 1, c = a + _side, d = c + 1;
        // X decreases away from the coast, reversing the grid's column axis.
        indices.addAll([a, b, c, b, d, c]);
      }
    }
    _geometry = MeshGeometry.fromArrays(
      positions: _positions,
      normals: _normals,
      colors: _colors,
      indices: indices,
      storage: GeometryStorage.updatable,
    );
    final root = Node(name: 'coastal sea', mesh: Mesh(_geometry!, material))
      ..shadowCastingMode = ShadowCastingMode.off
      ..raycastable = false;
    final red = PhysicallyBasedMaterial()
      ..baseColorFactor = vm.Vector4(.6, .06, .045, 1)
      ..roughnessFactor = .55;
    for (var i = 0; i < 2; i++) {
      final buoy =
          Node(
              name: 'floating sea marker $i',
              mesh: Mesh(
                CylinderGeometry(bottomRadius: .45, topRadius: .3, height: .65),
                red,
              ),
            )
            ..position = vm.Vector3(
              -52 - i * 18,
              CoastalWaves.level,
              -15 + i * 43,
            )
            ..raycastable = false;
      root.add(buoy);
      _buoys.add(buoy);
      _buoyVelocities.add(0);
    }
    return root;
  }

  void update(double dt) {
    if (_geometry == null || dt <= 0) return;
    _time += dt;
    _material?.parameters.setFloat('sea_time', _time);
    for (var i = 0; i < _buoys.length; i++) {
      final buoy = _buoys[i];
      final sample = CoastalWaves.sample(
        buoy.position.x,
        buoy.position.z,
        _time,
      );
      final displacement = sample.position.y + .2 - buoy.position.y;
      _buoyVelocities[i] += (displacement * 14 - _buoyVelocities[i] * 5.5) * dt;
      buoy.position.y += _buoyVelocities[i] * dt;
      buoy.rotation = vm.Quaternion.fromTwoVectors(
        vm.Vector3(0, 1, 0),
        sample.normal,
      );
    }
    _pending += dt;
    if (_pending < 1 / 30) return;
    _pending %= 1 / 30;
    final watch = Stopwatch()..start();
    _write();
    _geometry!
      ..updatePositions(_positions)
      ..updateNormals(_normals)
      ..updateColors(_colors);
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
        final sample = CoastalWaves.sample(x, z.toDouble(), _time);
        final point = sample.position, normal = sample.normal;
        final at = row * _side + column;
        _positions[at * 3] = point.x;
        _positions[at * 3 + 1] = point.y;
        _positions[at * 3 + 2] = point.z;
        _normals[at * 3] = normal.x;
        _normals[at * 3 + 1] = normal.y;
        _normals[at * 3 + 2] = normal.z;
        _colors[at * 4] = sample.foam;
        _colors[at * 4 + 1] = 1;
        _colors[at * 4 + 2] = 1;
        _colors[at * 4 + 3] = 1;
      }
    }
  }
}
