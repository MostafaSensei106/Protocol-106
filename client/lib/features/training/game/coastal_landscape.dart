import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import 'facility_layout.dart';

double _smooth(double value) {
  final t = value.clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

double _noise(double x, double z) {
  double hash(double a, double b) {
    final value = math.sin(a * 127.1 + b * 311.7) * 43758.5453;
    return value - value.floorToDouble();
  }

  final ix = x.floorToDouble(), iz = z.floorToDouble();
  final u = _smooth(x - ix), v = _smooth(z - iz);
  final a = hash(ix, iz) * (1 - u) + hash(ix + 1, iz) * u;
  final b = hash(ix, iz + 1) * (1 - u) + hash(ix + 1, iz + 1) * u;
  return a * (1 - v) + b * v;
}

double _ridged(double x, double z) {
  var sum = 0.0, amplitude = .55, frequency = 1.0;
  for (var octave = 0; octave < 4; octave++) {
    final ridge = 1 - (2 * _noise(x * frequency, z * frequency) - 1).abs();
    sum += ridge * ridge * amplitude;
    frequency *= 2.07;
    amplitude *= .48;
  }
  return sum;
}

/// One recipe for the visible coast, elevation masks, rock seating and bathymetry.
/// The playable rectangle remains below its authoritative courtyard floor.
double coastalLandHeight(double x, double z) {
  final edge = -29 + math.sin(z * .028) * 5 + math.sin(z * .083) * 1.7;
  final inland = _smooth((x - edge + 8) / 12);
  if (inland == 0) return -12;
  final wx = x + (_noise(x * .016, z * .016) - .5) * 15;
  final wz = z + (_noise(x * .016 + 41, z * .016 - 17) - .5) * 15;
  double peak(double cx, double cz, double height, double width) =>
      height *
      math.exp(
        -((wx - cx) * (wx - cx) + (wz - cz) * (wz - cz)) / (width * width),
      );
  final mass =
      peak(154, 70, 65, 51) + peak(55, 185, 88, 43) + peak(170, -112, 57, 59);
  final ribs = _ridged(wx * .047, wz * .047);
  final drainage = math
      .pow(1 - (_noise(wx * .065, wz * .065) * 2 - 1).abs(), 6)
      .toDouble();
  final detail = (_noise(wx * .23, wz * .23) - .5) * 1.4;
  final border =
      (1 - _smooth((x - 195) / 35)) *
      (1 - _smooth((z - 210) / 30)) *
      (1 - _smooth((-135 - z) / 25));
  final mountain =
      (mass * (.7 + .45 * ribs) - drainage * mass * .12 + detail) * border;
  final dx = math.max(0.0, math.max(-23.5 - x, x - (CampusPlan.max.x + 1.5)));
  final dz = math.max(0.0, math.max(-75.0 - z, z - (CampusPlan.max.z + 2)));
  final away = _smooth(math.sqrt(dx * dx + dz * dz) / 18);
  final land = -1.1 + away * mountain;
  return -12 * (1 - inland) + land * inland;
}

vm.Vector3 coastalLandNormal(double x, double z) => vm.Vector3(
  coastalLandHeight(x - .25, z) - coastalLandHeight(x + .25, z),
  .5,
  coastalLandHeight(x, z - .25) - coastalLandHeight(x, z + .25),
).normalized();

/// Patchy low-altitude cover, shared with the landscape's meadow tint.
double coastalVegetationCover(double x, double z) {
  final height = coastalLandHeight(x, z), normal = coastalLandNormal(x, z);
  return _smooth((height - .5) / 3) *
      (1 - _smooth((height - 24) / 12)) *
      _smooth((normal.y - .64) / .28) *
      _smooth((_noise(x / 18, z / 18) - .32) / .32);
}

/// Seat plants on the actual 2.5 m triangulated terrain, rather than its recipe.
double coastalRenderedHeight(double x, double z) {
  final ix = ((x + 90) / 2.5).floor(), iz = ((z + 160) / 2.5).floor();
  final x0 = -90 + ix * 2.5, z0 = -160 + iz * 2.5;
  final u = (x - x0) / 2.5, v = (z - z0) / 2.5;
  final a = coastalLandHeight(x0, z0), b = coastalLandHeight(x0 + 2.5, z0);
  final c = coastalLandHeight(x0, z0 + 2.5),
      d = coastalLandHeight(x0 + 2.5, z0 + 2.5);
  return u + v <= 1
      ? a + (b - a) * u + (c - a) * v
      : d + (c - d) * (1 - u) + (b - d) * (1 - v);
}

Node buildCoastalLandscape(Material rock) {
  const columns = 129, rows = 161;
  final positions = Float32List(columns * rows * 3);
  final normals = Float32List(columns * rows * 3);
  final uv = Float32List(columns * rows * 2);
  final tangents = Float32List(columns * rows * 4);
  final indices = <int>[];
  for (var row = 0; row < rows; row++) {
    for (var col = 0; col < columns; col++) {
      final x = -90 + col * 2.5, z = -160 + row * 2.5;
      final index = row * columns + col;
      final normal = coastalLandNormal(x, z);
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
  final root =
      Node(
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
  final boulders = InstancedMesh(
    geometry: IcosphereGeometry(radius: 1, subdivisions: 2),
    material: rock,
    cullInstances: true,
  );
  final random = math.Random(4106);
  for (var i = 0; i < 220; i++) {
    final x = 30 + random.nextDouble() * 157;
    final z = -130 + random.nextDouble() * 310;
    final y = coastalLandHeight(x, z), normal = coastalLandNormal(x, z);
    if (y < 3 || normal.y < .62 || _noise(x / 19, z / 19) < .42) continue;
    final size = .55 + random.nextDouble() * 1.65;
    boulders.addInstance(
      vm.Matrix4.compose(
        vm.Vector3(x, y - size * .33, z),
        vm.Quaternion.euler(
          random.nextDouble() * .3,
          random.nextDouble() * 6.28,
          random.nextDouble() * .3,
        ),
        vm.Vector3(size * 1.3, size * .8, size),
      ),
    );
  }
  root.add(
    Node(name: 'grounded alpine talus clusters')
      ..shadowStatic = true
      ..raycastable = false
      ..addComponent(InstancedMeshComponent(boulders)),
  );
  return root;
}
