import 'dart:async';

import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

class ArenaMaterials {
  final _paths = <String>[];
  late PhysicallyBasedMaterial floor, wall, metal, wood;
  Future<void> load() async {
    final values = await Future.wait([
      _load('concrete_floor_02', vm.Vector2(8, 8), 0.45),
      _load('painted_plaster_wall', vm.Vector2(8, 2.3), 0.3),
      _load('blue_metal_plate', vm.Vector2(1.2, 1.2), 0.4),
      _load('plywood', vm.Vector2(1, 1), 0.28),
    ]);
    floor = values[0];
    wall = values[1];
    metal = values[2];
    wood = values[3];
  }

  Future<PhysicallyBasedMaterial> _load(
    String name,
    vm.Vector2 repeat,
    double normalScale,
  ) async {
    final textures = await Future.wait(
      ['albedo', 'normal', 'arm'].map((channel) async {
        final path = 'assets/resources/materials/$name/$channel.jpg';
        final texture = await loadTexture(path);
        _paths.add(path);
        return texture;
      }),
    );
    final uv = TextureTransform(scale: repeat);
    return PhysicallyBasedMaterial()
      ..baseColorFactor = vm.Vector4.all(1)
      ..baseColorTexture = textures[0]
      ..normalTexture = textures[1]
      ..metallicRoughnessTexture = textures[2]
      ..occlusionTexture = textures[2]
      ..metallicFactor = 1
      ..roughnessFactor = 1
      ..normalScale = normalScale
      ..occlusionStrength = 0.65
      ..baseColorTextureTransform = uv
      ..normalTextureTransform = uv
      ..metallicRoughnessTextureTransform = uv
      ..occlusionTextureTransform = uv;
  }

  void dispose() {
    for (final path in _paths) {
      unawaited(releaseTexture(path));
    }
    _paths.clear();
  }
}
