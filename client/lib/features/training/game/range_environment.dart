import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import 'arena_layout.dart';
import 'arena_materials.dart';
import 'terrain_layout.dart';
import 'terrain_surfaces.dart';

PhysicallyBasedMaterial rangeColor(
  double r,
  double g,
  double b, {
  double metallic = 0,
  double roughness = .8,
}) => PhysicallyBasedMaterial()
  ..baseColorFactor = vm.Vector4(r, g, b, 1)
  ..roughnessFactor = roughness
  ..metallicFactor = metallic;

Node rangePart(
  String name,
  vm.Vector3 at,
  vm.Vector3 size,
  Material material,
) =>
    Node(name: name, mesh: Mesh(CuboidGeometry(size), material))..position = at;

void buildRangeEnvironment(
  Scene scene,
  ArenaLayout arena,
  ArenaMaterials materials,
) {
  final terrain = arena.terrain;
  const step = TerrainLayout.spacing;
  // Small independent patches retain engine frustum culling on the ground.
  for (var iz = 0; iz < 88; iz += 11) {
    for (var ix = 0; ix < 88; ix += 11) {
      final positions = <double>[],
          normals = <double>[],
          uv = <double>[],
          colors = <double>[],
          indices = <int>[];
      for (var z = 0; z <= 11; z++) {
        for (var x = 0; x <= 11; x++) {
          final px = (ix + x) * step - TerrainLayout.extent,
              pz = (iz + z) * step - TerrainLayout.extent;
          positions.addAll([px, terrain.vertexHeight(px, pz), pz]);
          final normal = terrain.normal(px, pz);
          normals.addAll([normal.x, normal.y, normal.z]);
          uv.addAll([(px + 66) / 132, (pz + 66) / 132]);
          final weights = terrainWeights(terrain, px, pz);
          colors.addAll([weights.ground, weights.stone, weights.soil, 1]);
        }
      }
      for (var z = 0; z < 11; z++) {
        for (var x = 0; x < 11; x++) {
          final a = z * 12 + x, b = a + 1, c = a + 12, d = c + 1;
          indices.addAll([a, c, b, b, c, d]);
        }
      }
      scene.add(
        Node(
          name: 'terrain patch $ix $iz',
          mesh: Mesh(
            MeshGeometry.fromArrays(
              positions: Float32List.fromList(positions),
              normals: Float32List.fromList(normals),
              texCoords: Float32List.fromList(uv),
              colors: Float32List.fromList(colors),
              indices: indices,
            ),
            materials.terrain,
          ),
        ),
      );
    }
  }
  final water = rangeColor(.035, .19, .17, metallic: .32, roughness: .16);
  final positions = <double>[], uv = <double>[], indices = <int>[];
  for (var i = 0; i <= 88; i++) {
    final z = i * 1.5 - 66, x = terrain.riverX(z);
    positions.addAll([x - 2.6, -.32, z, x + 2.6, -.32, z]);
    uv.addAll([0, i / 5, 1, i / 5]);
    if (i < 88) {
      final a = i * 2;
      indices.addAll([a, a + 2, a + 1, a + 1, a + 2, a + 3]);
    }
  }
  scene.add(
    Node(
      name: 'winding forest stream',
      mesh: Mesh(
        MeshGeometry.fromArrays(
          positions: Float32List.fromList(positions),
          texCoords: Float32List.fromList(uv),
          indices: indices,
        ),
        water,
      ),
    )..shadowCastingMode = ShadowCastingMode.off,
  );
  final stone = rangeColor(.22, .25, .21),
      trim = rangeColor(.12, .13, .10),
      paint = rangeColor(.76, .64, .29);
  // River rocks break the straight water edge and catch highlights.
  final rockGeometry = SphereGeometry(radius: 1, segments: 8, rings: 6);
  for (var i = 0; i < 40; i++) {
    final z = -54 + i * 2.8, x = terrain.riverX(z) + (i.isEven ? -3.3 : 3.3);
    scene.add(
      Node(name: 'river rock', mesh: Mesh(rockGeometry, stone))
        ..position = vm.Vector3(x, terrain.height(x, z) + .08, z)
        ..scale = vm.Vector3(.35 + (i % 3) * .12, .22 + (i % 4) * .1, .5),
    );
  }
  for (final site in [vm.Vector3(-23, 1, -7), vm.Vector3(-25, 4, 26)]) {
    for (final side in [-1.0, 1.0]) {
      scene.add(
        rangePart(
          'cabin pitched roof',
          site + vm.Vector3(side * 1.62, 3.72, 0),
          vm.Vector3(3.8, .18, 6),
          trim,
        )..rotation = vm.Quaternion.axisAngle(vm.Vector3(0, 0, 1), -side * .5),
      );
      for (final z in [-2.6, 2.6]) {
        scene.add(
          rangePart(
            'timber corner post',
            site + vm.Vector3(side * 3.05, 1.6, z),
            vm.Vector3(.18, 3.2, .18),
            trim,
          ),
        );
      }
    }
    for (var i = 0; i < 13; i++) {
      final y = .3 + i * .21;
      scene.add(
        rangePart(
          'horizontal cabin siding',
          site + vm.Vector3(0, y, 2.61),
          vm.Vector3(6, .025, .04),
          trim,
        ),
      );
    }
    scene.add(
      rangePart(
        'cabin door lintel',
        site + vm.Vector3(0, 2.56, -2.65),
        vm.Vector3(2.2, .16, .22),
        paint,
      ),
    );
  }
  for (final site in [vm.Vector3(8, 0, -8), vm.Vector3(-8, 0, 29)]) {
    for (var i = 0; i < 25; i++) {
      for (final side in [-1.0, 1.0]) {
        scene.add(
          rangePart(
            'container corrugation',
            site + vm.Vector3(-2.9 + i * .24, 1.4, side * 1.54),
            vm.Vector3(.055, 2.65, .06),
            materials.metal,
          ),
        );
      }
    }
    for (final z in [-1.45, 1.45]) {
      scene.add(
        rangePart(
            'container open door',
            site + vm.Vector3(-4.0, 1.4, z),
            vm.Vector3(2, 2.8, .12),
            materials.metal,
          )
          ..rotation = vm.Quaternion.axisAngle(
            vm.Vector3(0, 1, 0),
            z.sign * .35,
          ),
      );
    }
  }
  // Lane lines, staggered firing bays and distance markers.
  for (final x in [-10.5, -3.5, 3.5, 10.5]) {
    scene.add(
      rangePart(
        'firing lane paint',
        vm.Vector3(x, .018, 18),
        vm.Vector3(.045, .012, 38),
        paint,
      )..shadowCastingMode = ShadowCastingMode.off,
    );
  }
  for (final z in [0.0, 10.0, 20.0, 30.0]) {
    scene.add(
      rangePart(
        'distance line',
        vm.Vector3(0, .02, z),
        vm.Vector3(21, .012, .06),
        paint,
      )..shadowCastingMode = ShadowCastingMode.off,
    );
  }
  // Thin water glints avoid expensive screen-space reflections.
  for (var i = 0; i < 30; i++) {
    final z = -48 + i * 3.2;
    scene.add(
      rangePart(
        'stream ripple',
        vm.Vector3(terrain.riverX(z) + math.sin(i.toDouble()), -.309, z),
        vm.Vector3(.7 + (i % 3) * .3, .006, .025),
        rangeColor(.16, .34, .31, roughness: .18),
      )..shadowCastingMode = ShadowCastingMode.off,
    );
  }
}

Node buildRangeTarget(
  Material plate,
  Material stand,
  Material chalk, {
  bool circular = false,
}) {
  final root = Node(
    name: circular
        ? 'circular steel training target'
        : 'black silhouette training target',
  );
  Node disk(
    String name,
    double radius,
    double inner,
    double z,
    Material material,
  ) {
    final positions = <double>[], normals = <double>[], indices = <int>[];
    const segments = 48;
    for (var i = 0; i <= segments; i++) {
      final angle = i * math.pi * 2 / segments;
      for (final r in [inner, radius]) {
        positions.addAll([math.cos(angle) * r, math.sin(angle) * r, z]);
        normals.addAll([0, 0, z < 0 ? -1.0 : 1.0]);
      }
      if (i < segments) {
        final at = i * 2;
        indices.addAll(
          z < 0
              ? [at, at + 3, at + 1, at, at + 2, at + 3]
              : [at, at + 1, at + 3, at, at + 3, at + 2],
        );
      }
    }
    return Node(
      name: name,
      mesh: Mesh(
        MeshGeometry.fromArrays(
          positions: Float32List.fromList(positions),
          normals: Float32List.fromList(normals),
          indices: indices,
        ),
        material,
      ),
    )..raycastable = false;
  }

  if (circular) {
    root.add(
      Node(
        name: 'black target disk',
        mesh: Mesh(SphereGeometry(radius: 1, segments: 32, rings: 16), plate),
      )..scale = vm.Vector3(.4, .4, .035),
    );
  } else {
    root.add(
      rangePart(
        'silhouette chest',
        vm.Vector3(0, 0, 0),
        vm.Vector3(.58, .8, .055),
        plate,
      ),
    );
    root.add(
      rangePart(
        'silhouette lower plate',
        vm.Vector3(0, -.55, 0),
        vm.Vector3(.52, .7, .055),
        plate,
      ),
    );
    root.add(
      Node(
          name: 'silhouette head plate',
          mesh: Mesh(SphereGeometry(radius: 1, segments: 24, rings: 12), plate),
        )
        ..position = vm.Vector3(0, .43, 0)
        ..scale = vm.Vector3(.18, .2, .03),
    );
  }
  for (final face in [-1.0, 1.0]) {
    for (final r in circular ? [.12, .24, .35] : [.1, .19, .26]) {
      root.add(disk('painted scoring ring', r, r - .009, face * .039, chalk));
    }
    root.add(disk('bullseye', .035, 0, face * .041, chalk));
  }
  root.add(
    rangePart(
      'target carrier stem',
      vm.Vector3(0, -.99, .04),
      vm.Vector3(.055, .4, .08),
      stand,
    ),
  );
  root.add(
    rangePart(
      'target carrier foot',
      vm.Vector3(0, -1.19, .04),
      vm.Vector3(.7, .06, .32),
      stand,
    ),
  );
  return root;
}
