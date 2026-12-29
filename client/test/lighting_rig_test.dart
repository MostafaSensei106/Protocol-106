import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:vector_math/vector_math.dart';
import 'package:protocol106_client/core/rendering/lighting_definition.dart';
import 'package:protocol106_client/core/rendering/local_volumetric_fog.dart';

void main() {
  Map<String, dynamic> readRig() =>
      jsonDecode(File('assets/data/lighting/range_106.json').readAsStringSync())
          as Map<String, dynamic>;

  test('Warehouse data describes bounded fixtures and compatible media', () {
    final rig = LightingRigDefinition.fromJson(readRig());
    expect(rig.id, 'range_106');
    expect(rig.lights.where((l) => l.kind == RigLightKind.spot), hasLength(8));
    expect(rig.lights.every((l) => l.range > 0), isTrue);
    expect(rig.lights.where((l) => l.nightOnly), hasLength(6));
    expect(rig.probes, hasLength(3));
    expect(rig.visibility['storm'], lessThan(rig.visibility['clear']!));
    expect(rig.fogVolumes.length, lessThanOrEqualTo(4));
  });

  test(
    'Volumes smoothly blend outside the warehouse without affecting spawn',
    () {
      final rig = LightingRigDefinition.fromJson(readRig());
      final volume = rig.postVolumes.firstWhere((v) => v.id == 'warehouse_eye');
      expect(volume.coverage(Vector3(0, 1.6, -18)), 0);
      expect(volume.coverage(Vector3(0, 1.6, 10)), 1);
      expect(volume.coverage(Vector3(16, 1.6, 10)), closeTo(.5, 1e-6));
      expect(volume.coverage(Vector3(17.5, 1.6, 10)), 0);
    },
  );

  test(
    'Reject duplicate fixture IDs, invalid cones and unsupported fog counts',
    () {
      var json = readRig();
      final lights = json['lights'] as List;
      lights.add(Map<String, dynamic>.from(lights.first as Map));
      expect(() => LightingRigDefinition.fromJson(json), throwsFormatException);
      json = readRig();
      (json['lights'] as List).first['innerCone'] = 1.5;
      expect(() => LightingRigDefinition.fromJson(json), throwsFormatException);
      json = readRig();
      final fog = json['fogVolumes'] as List;
      while (fog.length < 5) {
        fog.add({
          ...Map<String, dynamic>.from(fog.first as Map),
          'id': 'extra_${fog.length}',
        });
      }
      expect(() => LightingRigDefinition.fromJson(json), throwsFormatException);
    },
  );

  test('Reject nonfinite positions and zero-sized media before GPU upload', () {
    var json = readRig();
    (json['lights'] as List).first['position'] = [double.nan, 2, 3];
    expect(() => LightingRigDefinition.fromJson(json), throwsFormatException);
    json = readRig();
    (json['fogVolumes'] as List).first['extents'] = [0, 2, 3];
    expect(() => LightingRigDefinition.fromJson(json), throwsFormatException);
  });

  test(
    'Fog upload reflects legacy Z exactly once and retains physical units',
    () {
      final volume = LightingRegion(
        id: 'test',
        center: Vector3(2, 3, 10),
        extents: Vector3(1, 2, 4),
        density: .01,
      );
      final packed = LocalVolumetricFogPass.packVolumes(
        [volume],
        steps: 20,
        maxDistance: 60,
        time: 3,
      );
      // std140 min/density and max/phase arrays carry render-space bounds.
      double at(int index) => packed.getFloat32(index * 4, Endian.host);
      expect(at(2), -14);
      expect(at(18), -6);
      expect(at(3), closeTo(.01, 1e-6));
      expect(at(48), 1);
      expect(at(49), 20);
      expect(at(50), 60);
    },
  );
}
