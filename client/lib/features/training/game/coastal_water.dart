import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import 'coastal_waves.dart';
import 'coastal_breakers.dart';
import 'coastal_landscape.dart';

/// Decorative sea below the bounded training terrace, denser near the shore.
class CoastalWater {
  static const _side = 65;
  FmatMaterial? _material;
  CoastalBreakers? _breakers;
  late PlanarReflectorComponent reflector;
  final _uv = Float32List(_side * _side * 2);
  final _bed = Float32List(_side * _side);
  final _footprint = Float32List(_side * _side);
  double _baseX(int column) => -23.0 - math.pow(column / (_side - 1), 2) * 900;
  double _baseZ(int row) {
    final along = row / (_side - 1) * 2 - 1;
    return (along.sign * math.pow(along.abs(), 1.8) * 500).toDouble();
  }

  final _buoys = <Node>[];
  final _buoyVelocities = <double>[];
  final _positions = Float32List(_side * _side * 3);
  final _normals = Float32List(_side * _side * 3);
  final _colors = Float32List(_side * _side * 4);
  MeshGeometry? _geometry;
  double _time = 0, _pending = 0;
  int lastUpdateMicros = 0, peakUpdateMicros = 0;

  Node build(FmatMaterial material, {FmatMaterial? shoreMaterial}) {
    _material = material;
    for (var row = 0; row < _side; row++) {
      for (var column = 0; column < _side; column++) {
        final i = row * _side + column, x = _baseX(column), z = _baseZ(row);
        _uv[i * 2] = x;
        _uv[i * 2 + 1] = z;
        _bed[i] = coastalLandHeight(x, z);
        final sx =
            (_baseX(math.min(column + 1, _side - 1)) -
                    _baseX(math.max(column - 1, 0)))
                .abs() *
            .5;
        final sz =
            (_baseZ(math.min(row + 1, _side - 1)) -
                    _baseZ(math.max(row - 1, 0)))
                .abs() *
            .5;
        _footprint[i] = math.max(sx, sz) * 1.2;
      }
    }
    for (var i = 0; i < CoastalWaves.waves.length; i++) {
      final w = CoastalWaves.waves[i];
      material.parameters.setVec4(
        'wave_$i',
        vm.Vector4(w.dx, w.dz, w.k, w.amplitude),
      );
    }
    _syncPhases();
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
      texCoords: _uv,
      indices: indices,
      storage: GeometryStorage.updatable,
    );
    final surface =
        Node(name: 'coastal sea surface', mesh: Mesh(_geometry!, material))
          ..position = vm.Vector3(0, -CoastalWaves.level, 0)
          ..shadowCastingMode = ShadowCastingMode.off
          ..raycastable = false;
    reflector = PlanarReflectorComponent(
      resolutionScale: .35,
      overscan: 1.15,
      prefilterRoughness: true,
      blurMipLevels: 3,
      maxRoughness: .65,
      excludeNodes: {surface},
    )..enabled = false;
    final root = Node(name: 'coastal sea reflection plane')
      ..position = vm.Vector3(0, CoastalWaves.level, 0)
      ..raycastable = false
      ..add(surface)
      ..addComponent(reflector);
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
      surface.add(buoy);
      _buoys.add(buoy);
      _buoyVelocities.add(0);
    }
    if (shoreMaterial != null) {
      final breakers = _breakers = CoastalBreakers(shoreMaterial);
      surface.add(breakers.node);
    }
    return root;
  }

  Future<void> loadSpray() async {
    await _breakers?.loadSpray();
  }

  void setPaused(bool paused) => _breakers?.setPaused(paused);
  void dispose() => _breakers?.dispose();

  void _syncPhases() {
    CoastalWaves.advanceTo(_time);
    final p = CoastalWaves.phases;
    final parameters = _material?.parameters;
    if (parameters == null) return;
    parameters
      ..setVec4('phases_a', vm.Vector4(p[0], p[1], p[2], p[3]))
      ..setVec4('phases_b', vm.Vector4(p[4], p[5], p[6], p[7]));
  }

  void update(
    double dt, {
    vm.Vector3? sunDirection,
    double daylight = 1,
    bool highQuality = false,
    double? simulationTime,
  }) {
    if (_geometry == null || dt <= 0) return;
    _time = simulationTime ?? _time + dt;
    _breakers?.update(dt, _time);
    _syncPhases();
    _material?.parameters.setFloat('sea_time', _time);
    final sun = sunDirection ?? vm.Vector3(0, 1, 0);
    _material?.parameters.setVec4(
      'sun_axis',
      vm.Vector4(sun.x, sun.y, sun.z, daylight),
    );
    reflector.enabled = highQuality;
    for (var i = 0; i < _buoys.length; i++) {
      final buoy = _buoys[i];
      final sample = CoastalWaves.atWorld(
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
      for (var column = 0; column < _side; column++) {
        final at = row * _side + column;
        final x = _uv[at * 2], z = _uv[at * 2 + 1];
        final sample = CoastalWaves.sample(
          x,
          z,
          _time,
          footprint: _footprint[at],
        );
        final point = sample.position, normal = sample.normal;
        _positions[at * 3] = point.x;
        _positions[at * 3 + 1] = point.y;
        _positions[at * 3 + 2] = point.z;
        _normals[at * 3] = normal.x;
        _normals[at * 3 + 1] = normal.y;
        _normals[at * 3 + 2] = normal.z;
        _colors[at * 4] = sample.foam;
        _colors[at * 4 + 1] = ((point.y - _bed[at]) / 16).clamp(0.0, 1.0);
        _colors[at * 4 + 2] = 0;
        _colors[at * 4 + 3] = 1;
      }
    }
  }
}
