import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_scene/scene.dart';

import 'terrain_layout.dart';

/// A small, deterministic Tessendorf-style spectral water patch.
///
/// The inverse FFT runs over a 32 x 128 spectrum. Its output drives a denser
/// 33 x 129 mesh so the periodic seam is closed while the curved river banks
/// remain fixed in place.
final class FftOceanSurface {
  FftOceanSurface(this.terrain, {int seed = 106}) : _random = _XorShift(seed) {
    _initializeSpectrum();
  }

  static const crossCount = 32;
  static const flowCount = 128;
  static const meshCrossCount = crossCount + 1;
  static const meshFlowCount = flowCount + 1;
  static const halfWidth = 2.6;
  static const riverLength = TerrainLayout.extent * 2;
  static const meanHeight = -.32;
  static const _gravity = 9.81;
  static const _targetRmsHeight = .42;
  static const _choppiness = 1.55;

  final TerrainLayout terrain;
  final _XorShift _random;
  final int _count = crossCount * flowCount;
  late final Float64List _initialReal;
  late final Float64List _initialImaginary;
  late final Float64List _omega = Float64List(_count);
  late final Float64List _crossScale = Float64List(_count);
  late final Float64List _flowScale = Float64List(_count);
  late final Int32List _opposite = Int32List(_count);
  late final Float64List _heightReal = Float64List(_count);
  late final Float64List _heightImaginary = Float64List(_count);
  late final Float64List _crossReal = Float64List(_count);
  late final Float64List _crossImaginary = Float64List(_count);
  late final Float64List _flowReal = Float64List(_count);
  late final Float64List _flowImaginary = Float64List(_count);
  late final Float64List _height = Float64List(_count);
  late final Float64List _crossDisplacement = Float64List(_count);
  late final Float64List _flowDisplacement = Float64List(_count);
  late final Float64List _foam = Float64List(_count);
  late final Float32List _positions;
  late final Float32List _normals;
  late final Float32List _colors;
  late final List<int> _indices;
  MeshGeometry? _geometry;
  double _time = 0;
  int lastUpdateMicros = 0;
  int peakUpdateMicros = 0;
  late final Float64List _fftRowReal = Float64List(flowCount);
  late final Float64List _fftRowImaginary = Float64List(flowCount);
  late final Float64List _fftColumnReal = Float64List(crossCount);
  late final Float64List _fftColumnImaginary = Float64List(crossCount);

  Node build(Material material) {
    _positions = Float32List(meshCrossCount * meshFlowCount * 3);
    _normals = Float32List(meshCrossCount * meshFlowCount * 3);
    _colors = Float32List(meshCrossCount * meshFlowCount * 4);
    _indices = _buildIndices();
    _writeMesh();
    final geometry = MeshGeometry.fromArrays(
      positions: _positions,
      normals: _normals,
      colors: _colors,
      indices: _indices,
      storage: GeometryStorage.updatable,
    );
    _geometry = geometry;
    return Node(name: 'FFT river surface', mesh: Mesh(geometry, material))
      ..shadowCastingMode = ShadowCastingMode.off;
  }

  /// Advances the spectrum and updates the existing GPU vertex streams.
  void update(double dt) {
    final geometry = _geometry;
    if (geometry == null) return;
    final stopwatch = Stopwatch()..start();
    _time += dt.clamp(0.0, .05);
    _synthesize(_time);
    _writeMesh();
    geometry
      ..updatePositions(_positions)
      ..updateNormals(_normals)
      ..updateColors(_colors);
    stopwatch.stop();
    lastUpdateMicros = stopwatch.elapsedMicroseconds;
    peakUpdateMicros = math.max(peakUpdateMicros, lastUpdateMicros);
  }

  /// Exposes a copy for deterministic tests and profiling tools.
  Float64List sampleHeights(double time) {
    _synthesize(time);
    return Float64List.fromList(_height);
  }

  Float64List sampleFoam(double time) {
    _synthesize(time);
    return Float64List.fromList(_foam);
  }

  void _initializeSpectrum() {
    _initialReal = Float64List(_count);
    _initialImaginary = Float64List(_count);
    final powers = Float64List(_count);
    var totalPower = 0.0;
    final dx = 2 * halfWidth / crossCount;
    final dz = riverLength / flowCount;
    for (var row = 0; row < crossCount; row++) {
      final kx = _waveNumber(row, crossCount, dx);
      for (var column = 0; column < flowCount; column++) {
        final index = row * flowCount + column;
        _opposite[index] =
            ((crossCount - row) % crossCount) * flowCount +
            (flowCount - column) % flowCount;
        final kz = _waveNumber(column, flowCount, dz);
        final k = math.sqrt(kx * kx + kz * kz);
        if (k < 1e-6) continue;
        _omega[index] = math.sqrt(_gravity * k * _tanh(k * 1.8));
        _crossScale[index] = -_choppiness * kx / k;
        _flowScale[index] = -_choppiness * kz / k;
        final angle = math.atan2(kx, kz);
        final alongWind = math.cos(angle - .25);
        final directional = alongWind >= 0
            ? alongWind * alongWind
            : .08 * alongWind * alongWind;
        final logPrimary = math.log(k / .72) / .48;
        final logSecondary = math.log(k / 1.75) / .42;
        final peak = math.exp(-.5 * logPrimary * logPrimary);
        final chop = .22 * math.exp(-.5 * logSecondary * logSecondary);
        final highFrequencyDamping = math.exp(-.0018 * k * k);
        final power = (peak + chop) * directional * highFrequencyDamping;
        powers[index] = power;
        totalPower += power;
      }
    }
    if (totalPower <= 0) throw StateError('Ocean spectrum has no energy');

    final amplitudeScale = _targetRmsHeight * _count / 2;
    for (var i = 0; i < _count; i++) {
      final sigma = amplitudeScale * math.sqrt(powers[i] / totalPower);
      final (real, imaginary) = _random.gaussianPair();
      _initialReal[i] = real * sigma;
      _initialImaginary[i] = imaginary * sigma;
    }
    _synthesize(0);
  }

  void _synthesize(double time) {
    for (var row = 0; row < crossCount; row++) {
      for (var column = 0; column < flowCount; column++) {
        final index = row * flowCount + column;
        final omega = _omega[index];
        if (omega == 0) {
          _heightReal[index] = 0;
          _heightImaginary[index] = 0;
          _crossReal[index] = 0;
          _crossImaginary[index] = 0;
          _flowReal[index] = 0;
          _flowImaginary[index] = 0;
          continue;
        }
        final opposite = _opposite[index];
        final phase = omega * time;
        final cosine = math.cos(phase), sine = math.sin(phase);
        final h0r = _initialReal[index], h0i = _initialImaginary[index];
        final mirrorR = _initialReal[opposite],
            mirrorI = _initialImaginary[opposite];
        final real =
            h0r * cosine - h0i * sine + mirrorR * cosine - mirrorI * sine;
        final imaginary =
            h0r * sine + h0i * cosine - mirrorR * sine - mirrorI * cosine;
        _heightReal[index] = real;
        _heightImaginary[index] = imaginary;
        final crossScale = _crossScale[index];
        final flowScale = _flowScale[index];
        // Multiplication by -i turns each height coefficient into a horizontal
        // displacement, bunching the surface into narrow, pointed crests.
        _crossReal[index] = imaginary * crossScale;
        _crossImaginary[index] = -real * crossScale;
        _flowReal[index] = imaginary * flowScale;
        _flowImaginary[index] = -real * flowScale;
      }
    }

    _fft2(_heightReal, _heightImaginary, inverse: true);
    _fft2(_crossReal, _crossImaginary, inverse: true);
    _fft2(_flowReal, _flowImaginary, inverse: true);
    for (var i = 0; i < _count; i++) {
      _height[i] = _heightReal[i];
      _crossDisplacement[i] = _crossReal[i];
      _flowDisplacement[i] = _flowReal[i];
    }
    _calculateFoam();
  }

  void _calculateFoam() {
    final dx = 2 * halfWidth / crossCount;
    final dz = riverLength / flowCount;
    for (var row = 0; row < crossCount; row++) {
      final previousRow = (row - 1 + crossCount) % crossCount;
      final nextRow = (row + 1) % crossCount;
      for (var column = 0; column < flowCount; column++) {
        final previousColumn = (column - 1 + flowCount) % flowCount;
        final nextColumn = (column + 1) % flowCount;
        final index = row * flowCount + column;
        final dxx =
            (_crossDisplacement[nextRow * flowCount + column] -
                _crossDisplacement[previousRow * flowCount + column]) /
            (2 * dx);
        final dxz =
            (_flowDisplacement[nextRow * flowCount + column] -
                _flowDisplacement[previousRow * flowCount + column]) /
            (2 * dx);
        final dzx =
            (_crossDisplacement[row * flowCount + nextColumn] -
                _crossDisplacement[row * flowCount + previousColumn]) /
            (2 * dz);
        final dzz =
            (_flowDisplacement[row * flowCount + nextColumn] -
                _flowDisplacement[row * flowCount + previousColumn]) /
            (2 * dz);
        final jacobian = (1 + dxx) * (1 + dzz) - dxz * dzx;
        final foldFoam = ((.96 - jacobian) / .62).clamp(0.0, 1.0);
        final crestFoam = ((_height[index] - .22) / .46).clamp(0.0, 1.0);
        _foam[index] = math.max(foldFoam, crestFoam);
      }
    }
  }

  void _writeMesh() {
    final across = 2 * halfWidth / crossCount;
    final along = riverLength / flowCount;
    for (var row = 0; row < meshCrossCount; row++) {
      final sampleRow = row % crossCount;
      final lateral = row * across - halfWidth;
      final edge = (lateral.abs() / halfWidth).clamp(0.0, 1.0);
      final shoreFade = 1 - edge * edge * (3 - 2 * edge);
      for (var column = 0; column < meshFlowCount; column++) {
        final sampleColumn = column % flowCount;
        final sample = sampleRow * flowCount + sampleColumn;
        final vertex = row * meshFlowCount + column;
        final z = column * along - TerrainLayout.extent;
        final baseX = terrain.riverX(z) + lateral;
        final y = meanHeight + _height[sample] * shoreFade;
        _positions[vertex * 3] = baseX + _crossDisplacement[sample] * shoreFade;
        _positions[vertex * 3 + 1] = y;
        _positions[vertex * 3 + 2] = z + _flowDisplacement[sample] * shoreFade;
        final foam = _foam[sample] * shoreFade;
        _colors[vertex * 4] = foam;
        _colors[vertex * 4 + 1] = 1;
        _colors[vertex * 4 + 2] = 1;
        _colors[vertex * 4 + 3] = 1;
      }
    }
    _calculateNormals();
  }

  void _calculateNormals() {
    for (var row = 0; row < meshCrossCount; row++) {
      final left = math.max(0, row - 1),
          right = math.min(meshCrossCount - 1, row + 1);
      for (var column = 0; column < meshFlowCount; column++) {
        final back = math.max(0, column - 1),
            forward = math.min(meshFlowCount - 1, column + 1);
        final center = row * meshFlowCount + column;
        final leftIndex = left * meshFlowCount + column;
        final rightIndex = right * meshFlowCount + column;
        final backIndex = row * meshFlowCount + back;
        final forwardIndex = row * meshFlowCount + forward;
        final dxX = _positions[rightIndex * 3] - _positions[leftIndex * 3];
        final dxY =
            _positions[rightIndex * 3 + 1] - _positions[leftIndex * 3 + 1];
        final dxZ =
            _positions[rightIndex * 3 + 2] - _positions[leftIndex * 3 + 2];
        final dzX = _positions[forwardIndex * 3] - _positions[backIndex * 3];
        final dzY =
            _positions[forwardIndex * 3 + 1] - _positions[backIndex * 3 + 1];
        final dzZ =
            _positions[forwardIndex * 3 + 2] - _positions[backIndex * 3 + 2];
        final nx = dzY * dxZ - dzZ * dxY;
        final ny = dzZ * dxX - dzX * dxZ;
        final nz = dzX * dxY - dzY * dxX;
        final length = math.sqrt(nx * nx + ny * ny + nz * nz);
        if (length < 1e-8) {
          _normals[center * 3] = 0;
          _normals[center * 3 + 1] = 1;
          _normals[center * 3 + 2] = 0;
        } else {
          _normals[center * 3] = nx / length;
          _normals[center * 3 + 1] = ny / length;
          _normals[center * 3 + 2] = nz / length;
        }
      }
    }
  }

  List<int> _buildIndices() {
    final indices = <int>[];
    for (var row = 0; row < meshCrossCount - 1; row++) {
      for (var column = 0; column < meshFlowCount - 1; column++) {
        final a = row * meshFlowCount + column;
        final b = a + 1;
        final c = a + meshFlowCount;
        final d = c + 1;
        indices.addAll([a, c, b, b, c, d]);
      }
    }
    return indices;
  }

  static double _waveNumber(int sample, int count, double length) {
    final signed = sample <= count ~/ 2 ? sample : sample - count;
    return 2 * math.pi * signed / length;
  }

  static double _tanh(double value) {
    if (value > 10) return 1;
    final doubled = math.exp(2 * value);
    return (doubled - 1) / (doubled + 1);
  }

  void _fft2(Float64List real, Float64List imaginary, {required bool inverse}) {
    for (var row = 0; row < crossCount; row++) {
      final start = row * flowCount;
      for (var column = 0; column < flowCount; column++) {
        _fftRowReal[column] = real[start + column];
        _fftRowImaginary[column] = imaginary[start + column];
      }
      _fft1(_fftRowReal, _fftRowImaginary, inverse: inverse);
      for (var column = 0; column < flowCount; column++) {
        real[start + column] = _fftRowReal[column];
        imaginary[start + column] = _fftRowImaginary[column];
      }
    }
    for (var column = 0; column < flowCount; column++) {
      for (var row = 0; row < crossCount; row++) {
        final index = row * flowCount + column;
        _fftColumnReal[row] = real[index];
        _fftColumnImaginary[row] = imaginary[index];
      }
      _fft1(_fftColumnReal, _fftColumnImaginary, inverse: inverse);
      for (var row = 0; row < crossCount; row++) {
        final index = row * flowCount + column;
        real[index] = _fftColumnReal[row];
        imaginary[index] = _fftColumnImaginary[row];
      }
    }
  }

  static void _fft1(
    Float64List real,
    Float64List imaginary, {
    required bool inverse,
  }) {
    final n = real.length;
    var j = 0;
    for (var i = 1; i < n; i++) {
      var bit = n >> 1;
      while ((j & bit) != 0) {
        j ^= bit;
        bit >>= 1;
      }
      j ^= bit;
      if (i < j) {
        final r = real[i];
        real[i] = real[j];
        real[j] = r;
        final im = imaginary[i];
        imaginary[i] = imaginary[j];
        imaginary[j] = im;
      }
    }
    for (var size = 2; size <= n; size <<= 1) {
      final angle = (inverse ? 2 : -2) * math.pi / size;
      final stepReal = math.cos(angle), stepImaginary = math.sin(angle);
      for (var start = 0; start < n; start += size) {
        var twiddleReal = 1.0, twiddleImaginary = 0.0;
        final half = size >> 1;
        for (var offset = 0; offset < half; offset++) {
          final even = start + offset, odd = even + half;
          final oddReal =
              real[odd] * twiddleReal - imaginary[odd] * twiddleImaginary;
          final oddImaginary =
              real[odd] * twiddleImaginary + imaginary[odd] * twiddleReal;
          final evenReal = real[even], evenImaginary = imaginary[even];
          real[even] = evenReal + oddReal;
          imaginary[even] = evenImaginary + oddImaginary;
          real[odd] = evenReal - oddReal;
          imaginary[odd] = evenImaginary - oddImaginary;
          final nextReal =
              twiddleReal * stepReal - twiddleImaginary * stepImaginary;
          twiddleImaginary =
              twiddleReal * stepImaginary + twiddleImaginary * stepReal;
          twiddleReal = nextReal;
        }
      }
    }
    if (inverse) {
      for (var i = 0; i < n; i++) {
        real[i] /= n;
        imaginary[i] /= n;
      }
    }
  }
}

final class _XorShift {
  _XorShift(int seed) : _state = seed == 0 ? 1 : seed;
  int _state;
  double? _spare;

  double _unit() {
    var value = _state;
    value ^= value << 13;
    value ^= value >> 17;
    value ^= value << 5;
    _state = value & 0x7fffffff;
    return (_state + 1) / 0x80000000;
  }

  (double, double) gaussianPair() {
    return (_normal(), _normal());
  }

  double _normal() {
    final spare = _spare;
    if (spare != null) {
      _spare = null;
      return spare;
    }
    final radius = math.sqrt(-2 * math.log(_unit()));
    final angle = 2 * math.pi * _unit();
    _spare = radius * math.sin(angle);
    return radius * math.cos(angle);
  }
}
