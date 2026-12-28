import 'dart:math' as math;

import 'package:vector_math/vector_math.dart';

/// Dispersive deep-water waves shared by the mesh, foam and floating markers.
abstract final class CoastalWaves {
  static const level = -6.1;
  static const components = [
    (18.0, .34, -.94, .34),
    (9.0, .15, -.71, -.71),
    (4.2, .065, -.45, .893),
    (1.8, .025, -.99, -.14),
  ];

  static ({Vector3 position, Vector3 normal, double foam}) sample(
    double x,
    double z,
    double time,
  ) {
    var px = x, pz = z, y = level;
    var dx = Vector3(1, 0, 0), dz = Vector3(0, 0, 1);
    for (final (length, amplitude, ux, uz) in components) {
      final k = 2 * math.pi / length, omega = math.sqrt(9.81 * k);
      final phase = k * (ux * x + uz * z) - omega * time;
      final s = math.sin(phase), c = math.cos(phase);
      final q = .42;
      px += q * amplitude * ux * c;
      pz += q * amplitude * uz * c;
      y += amplitude * s;
      dx += Vector3(
        -q * amplitude * k * ux * ux * s,
        amplitude * k * ux * c,
        -q * amplitude * k * ux * uz * s,
      );
      dz += Vector3(
        -q * amplitude * k * ux * uz * s,
        amplitude * k * uz * c,
        -q * amplitude * k * uz * uz * s,
      );
    }
    final normal = dz.cross(dx).normalized();
    final wash = (.5 + .5 * math.sin(z * .32 - time * 1.2));
    final shore = math.exp(
      -math.pow((x + 33 + math.sin(z * .11) * 2) / 4.5, 2),
    );
    final crest = ((y - level - .26) * 3).clamp(0.0, .5);
    return (
      position: Vector3(px, y, pz),
      normal: normal,
      foam: (shore * wash * .78 + crest).clamp(0, 1),
    );
  }
}
