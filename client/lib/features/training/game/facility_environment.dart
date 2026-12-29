import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_scene/scene.dart';
import 'package:flutter/widgets.dart' as fw;
import 'package:vector_math/vector_math.dart' as vm;

import '../../../core/rendering/surface_box.dart';
import '../../../core/rendering/game_scene_space.dart';
import '../../../core/rendering/scene_lighting_controller.dart';
import 'arena_materials.dart';
import 'coastal_water.dart';
import 'coastal_landscape.dart';
import 'facility_layout.dart';

part 'campus_environment.dart';

class FacilityGeometryCache {
  final _boxes = <(double, double, double, double), MeshGeometry>{};
  MeshGeometry box(vm.Vector3 size, {double tileMeters = 2}) =>
      _boxes.putIfAbsent((size.x, size.y, size.z, tileMeters), () {
        final data = buildSurfaceBox(size, tileMeters: tileMeters);
        return MeshGeometry.fromArrays(
          positions: data.positions,
          normals: data.normals,
          texCoords: data.texCoords,
          tangents: data.tangents,
          indices: data.indices,
        );
      });
  void clear() => _boxes.clear();
}

/// The concept's architectural details; collision solids come from FacilityLayout.
CoastalWater buildFacilityEnvironment(
  Scene scene,
  ArenaMaterials materials,
  FacilityGeometryCache geometry, {
  required SceneLightingController lighting,
  required double Function() simulationTime,
}) {
  final root = Node(name: 'Range 106 coastal warehouse');
  final batch = _FacilityBatch(root, geometry);
  final steel = _color(.035, .055, .07, metallic: .7, roughness: .42);
  final seam = _color(.09, .105, .11, roughness: .9);
  final coral = _color(.68, .12, .12, roughness: .72)..depthLayer = 1;
  final white = _color(.72, .75, .71, roughness: .75)..depthLayer = 1;
  final cyanGlow = _color(.08, .55, .65, emission: vm.Vector3(.2, 3.5, 4.3));
  final coralGlow = _color(.7, .08, .09, emission: vm.Vector3(3.5, .19, .22));
  final whiteGlow = _color(.8, .78, .71, emission: vm.Vector3(4, 3.7, 3.1));
  lighting.bindEmission(whiteGlow);
  lighting.bindEmission(cyanGlow);
  lighting.bindEmission(coralGlow);
  final slabRandom = math.Random(10673);
  final slabMesh = InstancedMesh(
    geometry: geometry.box(vm.Vector3(2.96, .065, 2.96), tileMeters: 3.2),
    material: materials.concrete,
    cullInstances: true,
  );
  for (final pad in CampusPlan.paving) {
    final rows = (pad.depth / 3).round(), columns = (pad.width / 3).round();
    for (var row = 0; row < rows; row++) {
      for (var col = 0; col < columns; col++) {
        final cx = pad.x - pad.width / 2 + 1.5 + col * 3;
        final cz = pad.z - pad.depth / 2 + 1.5 + row * 3;
        if (CampusPlan.roads.any(
          (road) =>
              (cx - road.x).abs() < road.width / 2 + 1.48 &&
              (cz - road.z).abs() < road.depth / 2 + 1.48,
        ))
          continue;
        final shade = .78 + slabRandom.nextDouble() * .2;
        slabMesh.addInstance(
          vm.Matrix4.compose(
            vm.Vector3(
              pad.x - pad.width / 2 + 1.5 + col * 3,
              -.018,
              pad.z - pad.depth / 2 + 1.5 + row * 3,
            ),
            vm.Quaternion.axisAngle(
              vm.Vector3(0, 1, 0),
              slabRandom.nextInt(4) * math.pi / 2,
            ),
            vm.Vector3.all(1),
          ),
          color: vm.Vector4(shade, shade * .99, shade * .97, 1),
        );
      }
    }
  }
  root.add(
    Node(name: 'individual concrete paving slabs')
      ..shadowStatic = true
      ..shadowCastingMode = ShadowCastingMode.off
      ..raycastable = false
      ..addComponent(InstancedMeshComponent(slabMesh)),
  );
  root.add(_buildCampusRoadSurface(materials.asphalt));
  _buildCampusDetails(root, batch, materials, simulationTime, lighting);
  // Four concrete fins divide the three broad sloping glass roof fields.
  final fin = _profileGeometry([
    (7.8, 0.0),
    (8.7, 0.0),
    (13.05, 12.7),
    (13.05, 13.8),
    (7.8, 13.8),
  ], .62);
  final fins = InstancedMesh(geometry: fin, material: materials.facade);
  for (final x in FacilityLayout.ribs) {
    fins.addInstance(vm.Matrix4.translationValues(x, 0, 0));
  }
  root.add(
    Node(name: 'concrete roof fins')
      ..shadowStatic = true
      ..addComponent(InstancedMeshComponent(fins)),
  );
  final angle = math.atan2(
    FacilityLayout.roofBack - FacilityLayout.roofFront,
    FacilityLayout.roofRun,
  );
  final slope = vm.Quaternion.axisAngle(vm.Vector3(1, 0, 0), -angle);
  final length = math.sqrt(
    math.pow(FacilityLayout.roofBack - FacilityLayout.roofFront, 2) +
        FacilityLayout.roofRun * FacilityLayout.roofRun,
  );
  for (final x in FacilityLayout.bays) {
    for (var column = 0; column <= 5; column++) {
      batch.box(
        'roof longitudinal mullion',
        vm.Vector3(x - 4.675 + column * 1.87, 10.40, 6.5),
        vm.Vector3(.07, .1, length + .15),
        steel,
        rotation: slope,
      );
    }
    for (var row = 0; row <= 6; row++) {
      final t = row / 6;
      batch.box(
        'roof cross mullion',
        vm.Vector3(x, FacilityLayout.roofFront + t * 4.3 + .06, t * 13),
        vm.Vector3(9.42, .085, .08),
        steel,
        rotation: slope,
      );
    }
  }

  final cladding = _profileGeometry([
    (8.05, 0.0),
    (12.5, 13.0),
    (12.5, 42.0),
    (8.05, 42.0),
  ], .14);
  for (final side in [-1.0, 1.0]) {
    root.add(
      Node(
          name: 'upper metal roof enclosure',
          mesh: Mesh(cladding, materials.cladding),
        )
        ..position = vm.Vector3(side * 15.23, 0, 0)
        ..shadowStatic = true,
    );
    for (final z in [4.0, 10.0, 16.0, 22.0, 28.0, 34.0, 40.0]) {
      batch.box(
        'side glazing upright',
        vm.Vector3(side * 15.09, 4.9, z),
        vm.Vector3(.12, 2.5, .07),
        steel,
      );
      batch.box(
        'side concrete seam',
        vm.Vector3(side * 15.26, 1.7, z),
        vm.Vector3(.018, 3.1, .022),
        seam,
        shadow: false,
      );
    }
    batch.box(
      'side window sill',
      vm.Vector3(side * 15.09, 3.7, 21),
      vm.Vector3(.13, .09, 42),
      steel,
    );
    batch.box(
      'side window head',
      vm.Vector3(side * 15.09, 6.1, 21),
      vm.Vector3(.13, .09, 42),
      steel,
    );
    // Open upper and lower doors are left free of window bars and colliders.
    for (final height in [2.6, 5.5]) {
      batch.box(
        'cyan access door lintel',
        vm.Vector3(side * 11.4, height, -.32),
        vm.Vector3(1.3, .06, .08),
        cyanGlow,
        shadow: false,
      );
    }
    batch.box(
      'access door upright',
      vm.Vector3(side * 10.58, 4.15, -.32),
      vm.Vector3(.045, 1.8, .07),
      cyanGlow,
      shadow: false,
    );
    for (final pane in [(side * 8.05, 5.1), (side * 13.35, 2.3)]) {
      _windowBars(batch, pane.$1, pane.$2, steel);
    }
    batch.box(
      'concrete facade panel joint',
      vm.Vector3(side * 10, 7.2, -.307),
      vm.Vector3(.022, 1.8, .014),
      seam,
      shadow: false,
    );
    for (var i = 0; i < 3; i++) {
      batch.box(
        'roof extraction housing',
        vm.Vector3(side * 10, 12.95, 21 + i * 7),
        vm.Vector3(2.4, .9, 1.5),
        materials.cladding,
      );
      for (var vent = 0; vent < 5; vent++) {
        batch.box(
          'extraction louvre',
          vm.Vector3(side * 10 - .9 + vent * .45, 12.95, 20.23 + i * 7),
          vm.Vector3(.25, .52, .035),
          seam,
          shadow: false,
        );
      }
    }
  }
  _windowBars(batch, 0, 9.2, steel);
  for (final x in [-4.8, 0.0, 4.8]) {
    batch.box(
      'garage light housing',
      vm.Vector3(x, 2.66, .55),
      vm.Vector3(3.3, .1, .22),
      steel,
    );
    batch.box(
      'garage cyan light',
      vm.Vector3(x, 2.59, .5),
      vm.Vector3(3, .035, .14),
      cyanGlow,
      shadow: false,
    );
  }

  // Tread plates, handrails and exposed brackets give the balconies thickness.
  for (final x in [-13.0, -7.0, 1.0, 7.0, 13.0, 17.0]) {
    batch.beam(
      'balcony diagonal bracket',
      vm.Vector3(x, 1.65, -.2),
      vm.Vector3(x, 2.72, -2.25),
      .12,
      steel,
    );
  }
  for (final x in [16.4, 18.6]) {
    batch.beam(
      'exterior stair handrail',
      vm.Vector3(x, 1.25, -10.1),
      vm.Vector3(x, 4.05, -2.6),
      .065,
      steel,
    );
    batch.beam(
      'exterior stair lower rail',
      vm.Vector3(x, .75, -10.1),
      vm.Vector3(x, 3.55, -2.6),
      .045,
      steel,
    );
    batch.beam(
      'external stair stringer',
      vm.Vector3(x, -.05, -10.1),
      vm.Vector3(x, 2.75, -2.6),
      .15,
      steel,
    );
  }

  for (final at in FacilityLayout.weaponMounts) {
    for (final dy in [-.25, .25]) {
      batch.box(
        'wall weapon support hook',
        at + vm.Vector3(0, dy, .02),
        vm.Vector3(.22, .035, .17),
        steel,
      );
    }
    batch.box(
      'weapon panel cyan label',
      at + vm.Vector3(0, -.65, -.025),
      vm.Vector3(.65, .035, .03),
      cyanGlow,
      shadow: false,
    );
  }

  // Coralline paint is actual surface geometry, with an explicit overlay layer.
  for (final x in [-7.0, -3.5, 3.5, 7.0]) {
    batch.box(
      'courtyard coral lane',
      vm.Vector3(x, .028, -13.5),
      vm.Vector3(.23, .008, 19),
      coral,
      shadow: false,
    );
  }
  for (final z in [-21.5, -10.0, 1.2, 10.0, 20.0, 30.0]) {
    batch.box(
      'range distance marker',
      vm.Vector3(0, .009, z),
      vm.Vector3(14, .008, .055),
      white,
      shadow: false,
    );
  }
  for (final x in [-6.0, 0.0, 6.0]) {
    batch.box(
      'barricade coral marking',
      vm.Vector3(x + .65, .45, 3.642),
      vm.Vector3(.35, .88, .015),
      coral,
      shadow: false,
    );
  }
  root.add(
    Node(
      name: 'facade diagonal coral flash',
      mesh: Mesh(
        _faceGeometry([
          vm.Vector3(12.5, .35, -.268),
          vm.Vector3(15.04, 2.9, -.268),
          vm.Vector3(15.04, 4.05, -.268),
          vm.Vector3(12.5, 1.5, -.268),
        ], vm.Vector3(0, 0, -1)),
        coral,
      ),
    )..shadowCastingMode = ShadowCastingMode.off,
  );
  _number106(batch, vm.Vector3(11.8, 7.25, -.32), white);
  for (final z in [-23.0, -8.0, 7.0, 22.0, 38.0]) {
    batch.box(
      'courtyard drain',
      vm.Vector3(20.5, .009, z),
      vm.Vector3(.18, .012, 3.5),
      steel,
      shadow: false,
    );
  }

  for (final x in [-8.0, 8.0]) {
    for (final z in [10.0, 29.0]) {
      batch.box(
        'interior luminaire housing',
        vm.Vector3(x, 6.4, z),
        vm.Vector3(3.9, .18, .32),
        steel,
      );
      batch.box(
        'interior neutral diffuser',
        vm.Vector3(x, 6.25, z),
        vm.Vector3(3.8, .075, .25),
        whiteGlow,
        shadow: false,
      );
    }
  }
  for (final x in [-12.0, 12.0]) {
    batch.box(
      'courtyard floodlight housing',
      vm.Vector3(x, 6.85, -.45),
      vm.Vector3(.9, .45, .45),
      steel,
    );
    batch.box(
      'courtyard floodlight diffuser',
      vm.Vector3(x, 6.6, -.6),
      vm.Vector3(.75, .04, .3),
      whiteGlow,
      shadow: false,
    );
  }
  for (final x in [-14.2, 14.2]) {
    batch.box(
      'entry coral light strip',
      vm.Vector3(x, .65, -.34),
      vm.Vector3(.045, .8, .065),
      coralGlow,
      shadow: false,
    );
  }
  for (final x in [-20.0, 20.0]) {
    for (final z in [-20.0, -7.0, 8.0, 28.0]) {
      batch.box(
        'terrace bollard',
        vm.Vector3(x, .55, z),
        vm.Vector3(.17, 1.1, .2),
        steel,
      );
      batch.box(
        'bollard cyan insert',
        vm.Vector3(x, .6, z - .11),
        vm.Vector3(.065, .72, .035),
        cyanGlow,
        shadow: false,
      );
    }
  }

  // Solid foundations, low terraces and rock outcrops replace the forest/river.
  batch.box(
    'cliff beneath training deck',
    vm.Vector3(-20.03, -4, 22.5),
    vm.Vector3(7.04, 7, 195),
    materials.rock,
    tileMeters: 3,
  );
  root.add(buildCoastalLandscape(materials.landscape));
  final rocks = InstancedMesh(
    geometry: IcosphereGeometry(radius: 1, subdivisions: 1),
    material: materials.rock,
    cullInstances: true,
  );
  final random = math.Random(106);
  for (var i = 0; i < 28; i++) {
    final z = -32 + i * 3.2;
    rocks.addInstance(
      vm.Matrix4.compose(
        vm.Vector3(
          -30 - random.nextDouble() * 5,
          coastalLandHeight(-33, z) - 1.8,
          z,
        ),
        vm.Quaternion.euler(
          random.nextDouble(),
          random.nextDouble(),
          random.nextDouble(),
        ),
        vm.Vector3(
          2.5 + random.nextDouble() * 3,
          3 + random.nextDouble() * 2,
          3 + random.nextDouble() * 3,
        ),
      ),
    );
  }
  root.add(
    Node(name: 'coastal rock outcrops')
      ..shadowStatic = true
      ..addComponent(InstancedMeshComponent(rocks)),
  );

  scene.add(root);
  final sea = CoastalWater();
  scene.add(
    sea.build(materials.coastalWater, shoreMaterial: materials.shoreFoam),
  );
  return sea;
}

void _windowBars(_FacilityBatch batch, double x, double width, Material steel) {
  final columns = (width / 1.65).ceil();
  for (var i = 0; i <= columns; i++) {
    batch.box(
      'facade window mullion',
      vm.Vector3(x - width / 2 + i * width / columns, 4.9, -.11),
      vm.Vector3(.055, 2.48, .075),
      steel,
    );
  }
  for (final y in [3.7, 4.9, 6.1]) {
    batch.box(
      'facade window horizontal',
      vm.Vector3(x, y, -.11),
      vm.Vector3(width, .055, .075),
      steel,
    );
  }
}

PhysicallyBasedMaterial _color(
  double r,
  double g,
  double b, {
  double metallic = 0,
  double roughness = .7,
  vm.Vector3? emission,
}) => PhysicallyBasedMaterial()
  ..baseColorFactor = vm.Vector4(r, g, b, 1)
  ..metallicFactor = metallic
  ..roughnessFactor = roughness
  ..emissiveFactor = emission == null
      ? vm.Vector4.zero()
      : vm.Vector4(emission.x, emission.y, emission.z, 1);

class _FacilityBatch {
  _FacilityBatch(this.root, this.geometry);
  final Node root;
  final FacilityGeometryCache geometry;
  final _groups = <(Geometry, Material, bool), InstancedMesh>{};
  void box(
    String name,
    vm.Vector3 at,
    vm.Vector3 size,
    Material material, {
    vm.Quaternion? rotation,
    bool shadow = true,
    double tileMeters = 2,
  }) {
    final mesh = geometry.box(size, tileMeters: tileMeters);
    final group = _groups.putIfAbsent((mesh, material, shadow), () {
      final instances = InstancedMesh(
        geometry: mesh,
        material: material,
        cullInstances: true,
      );
      root.add(
        Node(name: name)
          ..shadowStatic = true
          ..raycastable = false
          ..shadowCastingMode = shadow
              ? ShadowCastingMode.on
              : ShadowCastingMode.off
          ..addComponent(InstancedMeshComponent(instances)),
      );
      return instances;
    });
    final center = size.y < .025 && at.y >= 0 && at.y < .03
        ? at + vm.Vector3(0, .02, 0)
        : at;
    group.addInstance(
      vm.Matrix4.compose(
        center,
        rotation ?? vm.Quaternion.identity(),
        vm.Vector3.all(1),
      ),
    );
  }

  void beam(
    String name,
    vm.Vector3 start,
    vm.Vector3 end,
    double width,
    Material material,
  ) {
    final delta = end - start;
    box(
      name,
      (start + end) * .5,
      vm.Vector3(width, delta.length, width),
      material,
      rotation: vm.Quaternion.fromTwoVectors(
        vm.Vector3(0, 1, 0),
        delta.normalized(),
      ),
    );
  }
}

void _number106(_FacilityBatch batch, vm.Vector3 origin, Material paint) {
  const digits = ['bc', 'abcdef', 'acdefg'];
  for (var digit = 0; digit < digits.length; digit++) {
    final x = origin.x + digit * .7;
    for (final segment in digits[digit].split('')) {
      final (dx, dy, horizontal) = switch (segment) {
        'a' => (0.0, .65, true),
        'b' => (.25, .325, false),
        'c' => (.25, -.325, false),
        'd' => (0.0, -.65, true),
        'e' => (-.25, -.325, false),
        'f' => (-.25, .325, false),
        _ => (0.0, 0.0, true),
      };
      batch.box(
        'warehouse 106 stencil',
        vm.Vector3(x + dx, origin.y + dy, origin.z),
        horizontal ? vm.Vector3(.47, .075, .02) : vm.Vector3(.075, .56, .02),
        paint,
        shadow: false,
      );
    }
  }
}

MeshGeometry _profileGeometry(List<(double, double)> profile, double width) {
  final faces = <(List<vm.Vector3>, vm.Vector3)>[];
  final left = [for (final (y, z) in profile) vm.Vector3(-width / 2, y, z)];
  final right = [for (final (y, z) in profile) vm.Vector3(width / 2, y, z)];
  faces
    ..add((left, vm.Vector3(-1, 0, 0)))
    ..add((right, vm.Vector3(1, 0, 0)));
  var center = vm.Vector3.zero();
  for (final point in left) {
    center += point;
  }
  center /= left.length.toDouble();
  for (var i = 0; i < profile.length; i++) {
    final j = (i + 1) % profile.length;
    final middle = (left[i] + left[j]) * .5 - center;
    faces.add((
      [left[i], right[i], right[j], left[j]],
      vm.Vector3(0, middle.y, middle.z),
    ));
  }
  return _facesGeometry(faces);
}

MeshGeometry _faceGeometry(List<vm.Vector3> face, vm.Vector3 outward) =>
    _facesGeometry([(face, outward)]);

MeshGeometry _facesGeometry(List<(List<vm.Vector3>, vm.Vector3)> faces) {
  final positions = <double>[],
      normals = <double>[],
      uv = <double>[],
      tangents = <double>[];
  final indices = <int>[];
  for (final (source, outward) in faces) {
    var points = source;
    var normal = (points[1] - points[0])
        .cross(points[2] - points[0])
        .normalized();
    if (normal.dot(outward) < 0) {
      points = points.reversed.toList();
      normal = (points[1] - points[0])
          .cross(points[2] - points[0])
          .normalized();
    }
    vm.Vector2 coord(vm.Vector3 p) => normal.x.abs() > .5
        ? vm.Vector2(p.z / 1.8, p.y / 1.8)
        : normal.y.abs() > .5
        ? vm.Vector2(p.x / 1.8, p.z / 1.8)
        : vm.Vector2(p.x / 1.8, p.y / 1.8);
    final a = coord(points[0]), b = coord(points[1]), c = coord(points[2]);
    final e1 = points[1] - points[0], e2 = points[2] - points[0];
    final du1 = b.x - a.x, dv1 = b.y - a.y, du2 = c.x - a.x, dv2 = c.y - a.y;
    final determinant = du1 * dv2 - du2 * dv1;
    final tangent = ((e1 * dv2 - e2 * dv1) / determinant).normalized();
    final bitangent = (e2 * du1 - e1 * du2) / determinant;
    final sign = normal.cross(tangent).dot(bitangent) < 0 ? -1.0 : 1.0;
    final base = positions.length ~/ 3;
    for (final point in points) {
      positions.addAll([point.x, point.y, point.z]);
      normals.addAll([normal.x, normal.y, normal.z]);
      final tex = coord(point);
      uv.addAll([tex.x, tex.y]);
      tangents.addAll([tangent.x, tangent.y, tangent.z, sign]);
    }
    for (var i = 1; i < points.length - 1; i++) {
      indices.addAll([base, base + i, base + i + 1]);
    }
  }
  return MeshGeometry.fromArrays(
    positions: Float32List.fromList(positions),
    normals: Float32List.fromList(normals),
    texCoords: Float32List.fromList(uv),
    tangents: Float32List.fromList(tangents),
    indices: indices,
  );
}
