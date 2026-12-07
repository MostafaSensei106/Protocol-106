import 'dart:async';

import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import '../../../core/rendering/surface_profiles.dart';

class ArenaMaterials {
  final _paths = <String>[];
  final _textures = <String, List<TextureSource>>{};
  final surfaces = <SurfaceProfile, PhysicallyBasedMaterial>{};
  late PhysicallyBasedMaterial floor, wall, metal, wood, concrete;
  late PreprocessedMaterial terrain, water;
  Future<void> load() async {
    final values = await Future.wait([
      _load('gravelly_sand', vm.Vector2.all(1), 0.55),
      _load('painted_plaster_wall', vm.Vector2(8, 2.3), 0.3),
      _load('blue_metal_plate', vm.Vector2(1.2, 1.2), 0.4),
      _load('plywood', vm.Vector2(1, 1), 0.28),
      _load('concrete_floor_02', vm.Vector2.all(1), .75),
      _load('brown_mud_03', vm.Vector2.all(1), .65),
    ]);
    floor = values[0];
    wall = values[1];
    metal = values[2];
    wood = values[3];
    concrete = values[4];
    terrain = await loadFmatMaterial('assets/shaders/terrain_blend.fmat');
    water = await loadFmatMaterial('assets/shaders/fft_water.fmat');
    for (final entry in {
      'gravel': 'gravelly_sand',
      'stone': 'concrete_floor_02',
      'soil': 'brown_mud_03',
    }.entries) {
      for (var i = 0; i < 3; i++) {
        final source = _textures[entry.value]![i];
        terrain.parameters.setTexture(
          '${entry.key}_${['color', 'normal', 'arm'][i]}',
          source.sampledTexture!,
          sampler: source.sampledSampler,
        );
      }
    }
    for (final profile in SurfaceProfile.values) {
      surfaces[profile] = _material(
        profile.directory,
        _textures[profile.directory]!,
        vm.Vector2.all(1),
        profile.normalScale,
      )..name = profile.materialName;
    }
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
    _textures[name] = textures;
    return _material(name, textures, repeat, normalScale);
  }

  PhysicallyBasedMaterial _material(
    String name,
    List<TextureSource> textures,
    vm.Vector2 repeat,
    double normalScale,
  ) {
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
      ..baseColorTextureTransform = name == 'forest_floor'
          ? TextureTransform(scale: vm.Vector2(8, 8))
          : uv
      ..normalTextureTransform = uv
      ..metallicRoughnessTextureTransform = uv
      ..occlusionTextureTransform = uv;
  }

  void dispose() {
    for (final path in _paths) {
      unawaited(releaseTexture(path));
    }
    _paths.clear();
    _textures.clear();
    surfaces.clear();
  }
}
