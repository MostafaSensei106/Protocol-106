import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import '../../../core/rendering/surf_timing.dart';
import 'coastal_landscape.dart';
import 'coastal_waves.dart';

/// Resolves the land/sea intersection, instead of guessing a straight foam line.
double coastalWaterline(double z) {
  var sea = -55.0, land = -18.0;
  for (var i = 0; i < 18; i++) {
    final x = (sea + land) * .5;
    if (coastalLandHeight(x, z) < CoastalWaves.level) {
      sea = x;
    } else {
      land = x;
    }
  }
  return (sea + land) * .5;
}

class CoastalBreakers {
  CoastalBreakers(this.material) {
    for (var row = 0; row < _rows; row++) {
      final z = _startZ + row * .8;
      final edge = coastalWaterline(z);
      for (var col = 0; col < _width.length; col++) {
        final at = row * _width.length + col;
        final x = edge + _width[col];
        _uv.setAll(at * 2, [x, z]);
        _bed[at] = coastalLandHeight(x, z);
        _normals.setAll(at * 3, [0, 1, 0]);
      }
    }
    _write(0);
    final indices = <int>[];
    for (var row = 0; row < _rows - 1; row++) {
      for (var col = 0; col < _width.length - 1; col++) {
        final a = row * _width.length + col,
            b = a + 1,
            c = a + _width.length,
            d = c + 1;
        indices.addAll([a, c, b, b, c, d]);
      }
    }
    _geometry = MeshGeometry.fromArrays(
      positions: _positions,
      normals: _normals,
      texCoords: _uv,
      colors: _colors,
      indices: indices,
      storage: GeometryStorage.updatable,
    );
    node =
        Node(
            name: 'shoreline breakers and run-up',
            mesh: Mesh(_geometry, material),
          )
          ..shadowCastingMode = ShadowCastingMode.off
          ..raycastable = false;
  }
  static const _rows = 251, _startZ = -80.0;
  static const _width = [-5.0, -3.4, -2.0, -.8, 0.0, .7, 1.45];
  final FmatMaterial material;
  final _positions = Float32List(_rows * _width.length * 3);
  final _normals = Float32List(_rows * _width.length * 3);
  final _colors = Float32List(_rows * _width.length * 4);
  final _uv = Float32List(_rows * _width.length * 2);
  final _bed = Float32List(_rows * _width.length);
  late final MeshGeometry _geometry;
  late final Node node;
  final _spray = <({Node node, ParticleEmitterComponent emitter, double z})>[];
  final _previousPhase = <double>[];
  TextureSource? _texture;
  bool _disposed = false;
  double _pending = 0;

  Future<void> loadSpray() async {
    final texture = await loadTexture(
      'assets/resources/particles/smoke_volume.png',
    );
    if (_disposed) {
      unawaited(releaseTexture('assets/resources/particles/smoke_volume.png'));
      return;
    }
    _texture = texture;
    for (var i = 0; i < 10; i++) {
      final z = -68.0 + i * 20;
      final system = ParticleSystem(
        maxParticles: 24,
        shape: const ConeEmitterShape(angle: .55, radius: .6),
        spawner: Spawner(bursts: [ParticleBurst(time: 0, count: 12)]),
        looping: false,
        duration: 1.6,
        fixedStep: 1 / 120,
        seed: 106 + i,
        lifetime: const UniformFloat(.65, 1.5),
        startSize: const UniformFloat(.15, .38),
        startSpeed: const UniformFloat(2.2, 4.1),
        gravity: vm.Vector3(.7, -5.5, 0),
        modules: [
          LinearDragModule(.7),
          SizeOverLifeModule(
            CurveFloat(ParticleCurve.linear(from: 1, to: 3.0)),
          ),
          ColorOverLifeModule(
            GradientColor(
              ColorGradient([
                ColorStop(0, vm.Vector4(.8, .9, .95, .5)),
                ColorStop(1, vm.Vector4(.8, .9, .95, 0)),
              ]),
            ),
          ),
        ],
      );
      final emitter = ParticleEmitterComponent(
        system: system,
        material: SpriteMaterial(colorTexture: texture)..softDepthFade = .3,
      )..paused = true;
      final sprayNode = Node(name: 'breaking surf spray $i')
        ..position = vm.Vector3(coastalWaterline(z), CoastalWaves.level + .2, z)
        ..raycastable = false
        ..shadowCastingMode = ShadowCastingMode.off
        ..addComponent(emitter);
      node.add(sprayNode);
      _spray.add((node: sprayNode, emitter: emitter, z: z));
      _previousPhase.add(0);
    }
  }

  void update(double dt, double time) {
    for (var i = 0; i < _spray.length; i++) {
      final spray = _spray[i], phase = SurfTiming.phase(_spray[i].z, time);
      if (phase >= .36 &&
          (_previousPhase[i] < .36 || phase < _previousPhase[i])) {
        spray.emitter.system.reset();
        spray.emitter.paused = false;
      }
      _previousPhase[i] = phase;
    }
    _pending += dt;
    material.parameters.setFloat('surf_time', time);
    if (_pending < 1 / 30) return;
    _pending %= 1 / 30;
    _write(time);
    _geometry
      ..updatePositions(_positions)
      ..updateColors(_colors);
  }

  void _write(double time) {
    for (var row = 0; row < _rows; row++) {
      final z = _startZ + row * .8, phase = SurfTiming.phase(z, time);
      final impact = SurfTiming.impact(z, time);
      final front = -4.8 + math.min(phase / .55, 1.0) * 6.2;
      final wash = math.sin(math.pi * phase);
      for (var col = 0; col < _width.length; col++) {
        final at = row * _width.length + col,
            x = _uv[at * 2],
            offset = _width[col];
        final wave = CoastalWaves.sample(x, z, time);
        final crest = math.exp(-math.pow((offset - front) / .75, 2));
        final y = math.max(
          wave.position.y + .05 + crest * impact * .85,
          _bed[at] + .045,
        );
        final reached = (1 - (offset - front).clamp(0.0, 1.0));
        final edgeFade =
            ((offset + 5) / 1.4).clamp(0.0, 1.0) *
            ((1.6 - offset) / .7).clamp(0.0, 1.0);
        _positions.setAll(at * 3, [x, y, z]);
        _colors.setAll(at * 4, [
          ((crest * .9 + wash * .62) * reached * edgeFade).clamp(0.0, 1.0),
          0,
          0,
          1,
        ]);
      }
    }
  }

  void setPaused(bool paused) {
    for (final spray in _spray) {
      spray.emitter.paused = paused;
    }
  }

  void dispose() {
    _disposed = true;
    if (_texture != null) {
      unawaited(releaseTexture('assets/resources/particles/smoke_volume.png'));
      _texture = null;
    }
  }
}
