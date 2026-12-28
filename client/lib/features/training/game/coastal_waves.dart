import 'dart:math' as math;

import 'package:vector_math/vector_math.dart';

class OceanWave {
  OceanWave(double length, this.amplitude, double angle)
    : k = 2 * math.pi / length,
      dx = math.cos(angle),
      dz = math.sin(angle),
      omega = math.sqrt(9.81 * 2 * math.pi / length);
  final double amplitude, k, dx, dz, omega;
  double get length => 2 * math.pi / k;
}

/// GPU Gems / deep-water Gerstner model, adapted to the game's legacy space.
/// The horizontal Jacobian stays positive: sum(q * A * k) = 8 * .065 < 1.
abstract final class CoastalWaves {
  static const level = -6.1, horizontalSlope = .065;
  static final waves = <OceanWave>[
    OceanWave(57, .48, .22),
    OceanWave(36, .29, .62),
    OceanWave(23, .18, -.12),
    OceanWave(14.5, .105, .87),
    OceanWave(9.2, .06, -.36),
    OceanWave(5.8, .034, .43),
    OceanWave(3.7, .019, -.61),
    OceanWave(2.3, .01, 1.12),
  ];
  static final phases = List<double>.filled(8, 0);
  static double _phaseTime = double.nan;

  static void advanceTo(double time) {
    if (_phaseTime == time) return;
    _phaseTime = time;
    for (var i = 0; i < waves.length; i++) {
      phases[i] = (-waves[i].omega * time) % (2 * math.pi);
    }
  }

  static double _smooth(double value) {
    final t = value.clamp(0.0, 1.0);
    return t * t * (3 - 2 * t);
  }

  static ({Vector3 position, Vector3 normal, double foam}) sample(
    double x,
    double z,
    double time, {
    double footprint = 0,
  }) {
    advanceTo(time);
    var px = x, pz = z, y = level;
    final tx = Vector3(1, 0, 0), tz = Vector3(0, 0, 1);
    for (var i = 0; i < waves.length; i++) {
      final wave = waves[i];
      final fade = 1 - _smooth((footprint / wave.length - .18) / .32);
      final phase = wave.k * (wave.dx * x + wave.dz * z) + phases[i];
      final s = math.sin(phase), c = math.cos(phase);
      final sideways = horizontalSlope / wave.k * fade;
      final height = wave.amplitude * fade;
      px += sideways * wave.dx * c;
      pz += sideways * wave.dz * c;
      y += height * s;
      tx.add(
        Vector3(
          -horizontalSlope * fade * wave.dx * wave.dx * s,
          height * wave.k * wave.dx * c,
          -horizontalSlope * fade * wave.dx * wave.dz * s,
        ),
      );
      tz.add(
        Vector3(
          -horizontalSlope * fade * wave.dx * wave.dz * s,
          height * wave.k * wave.dz * c,
          -horizontalSlope * fade * wave.dz * wave.dz * s,
        ),
      );
    }
    final jacobian = tx.x * tz.z - tx.z * tz.x;
    return (
      position: Vector3(px, y, pz),
      normal: tz.cross(tx).normalized(),
      foam: _smooth((.9 - jacobian) / .35),
    );
  }

  /// Invert horizontal displacement before querying the height of a world point.
  static ({Vector3 position, Vector3 normal, double foam}) atWorld(
    double x,
    double z,
    double time,
  ) {
    var u = x, v = z;
    for (var i = 0; i < 4; i++) {
      final displaced = sample(u, v, time).position;
      u += x - displaced.x;
      v += z - displaced.z;
    }
    return sample(u, v, time);
  }
}
