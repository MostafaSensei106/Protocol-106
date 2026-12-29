import 'dart:async';

import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import '../../../core/rendering/surface_profiles.dart';
import '../../../core/rendering/surface_response.dart';

class ArenaMaterials {
  final _paths = <String>[];
  final _textures = <String, List<TextureSource>>{};
  final surfaces = <SurfaceProfile, PhysicallyBasedMaterial>{};
  late PhysicallyBasedMaterial floor, wall, metal, wood, concrete;
  late PhysicallyBasedMaterial facade, deck, rock, glazing;
  late PhysicallyBasedMaterial asphalt,
      cladding,
      shutter,
      rust,
      timber,
      brick,
      rubber;
  late FmatMaterial terrain, water, coastalWater, landscape, shoreFoam;
  Future<void> load() async {
    final values = await Future.wait([
      _load('gravelly_sand', vm.Vector2.all(1), 0.55),
      _load('painted_plaster_wall', vm.Vector2(8, 2.3), 0.3),
      _load('blue_metal_plate', vm.Vector2(1.2, 1.2), 0.4),
      _load('plywood', vm.Vector2(1, 1), 0.28),
      _load('concrete_floor_02', vm.Vector2.all(1), .75),
      _load('brown_mud_03', vm.Vector2.all(1), .65),
      _load('concrete_wall_009', vm.Vector2.all(1), .35),
      _load('metal_plate', vm.Vector2.all(1), .45),
      _load('rock_face', vm.Vector2.all(1), .65),
      _load('asphalt_02', vm.Vector2.all(1), .55),
      _load('corrugated_iron', vm.Vector2.all(1), .5),
      _load('painted_metal_shutter', vm.Vector2.all(1), .4),
      _load('rusty_metal_02', vm.Vector2.all(1), .5),
      _load('wooden_planks', vm.Vector2.all(1), .35),
      _load('factory_brick', vm.Vector2.all(1), .65),
      _load('rubber_tiles', vm.Vector2.all(1), .4),
    ]);
    floor = values[0];
    wall = values[1];
    metal = values[2];
    wood = values[3];
    concrete = values[4];
    facade = values[6]
      ..baseColorFactor = vm.Vector4(.82, .79, .73, 1)
      ..metallicFactor = 0
      ..roughnessFactor = 1.1;
    deck = values[7]
      ..baseColorFactor = vm.Vector4(.22, .27, .30, 1)
      ..roughnessFactor = 1.2;
    rock = values[8]
      ..baseColorFactor = vm.Vector4(.36, .40, .43, 1)
      ..metallicFactor = 0;
    asphalt = values[9]..metallicFactor = 0;
    cladding = values[10]..baseColorFactor = vm.Vector4(.26, .32, .36, 1);
    shutter = values[11]..baseColorFactor = vm.Vector4(.32, .39, .42, 1);
    rust = values[12];
    timber = values[13]..metallicFactor = 0;
    brick = values[14]..metallicFactor = 0;
    rubber = values[15]..metallicFactor = 0;
    glazing = PhysicallyBasedMaterial()
      ..baseColorFactor = vm.Vector4(.55, .65, .69, .18)
      ..alphaMode = AlphaMode.blend
      ..metallicFactor = 0
      ..roughnessFactor = .2
      ..doubleSided = true;
    terrain = await loadFmatMaterial('assets/shaders/terrain_blend.fmat');
    water = await loadFmatMaterial('assets/shaders/fft_water.fmat');
    coastalWater = await loadFmatMaterial('assets/shaders/coastal_water.fmat');
    shoreFoam = await loadFmatMaterial('assets/shaders/shore_foam.fmat');
    landscape = await loadFmatMaterial('assets/shaders/coastal_landscape.fmat');
    for (final entry in {
      'rock': 'rock_face',
      'earth': 'brown_mud_03',
      'snow': 'snow_02',
    }.entries) {
      for (final channel in ['color', 'normal']) {
        final path = 'build/terrain_materials/${entry.value}/$channel.png';
        final source = await loadTexture(path);
        _paths.add(path);
        landscape.parameters.setTextureSource('${entry.key}_$channel', source);
      }
    }
    for (final entry in {
      'gravel': 'gravelly_sand',
      'stone': 'concrete_floor_02',
      'soil': 'brown_mud_03',
    }.entries) {
      for (final channel in ['color', 'normal']) {
        final path = 'build/terrain_materials/${entry.value}/$channel.png';
        final source = await loadTexture(path);
        _paths.add(path);
        terrain.parameters.setTextureSource('${entry.key}_$channel', source);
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
    final response = SurfaceResponse.forTexture(name);
    return PhysicallyBasedMaterial()
      ..baseColorFactor = vm.Vector4.all(1)
      ..baseColorTexture = textures[0]
      ..normalTexture = textures[1]
      ..metallicRoughnessTexture = textures[2]
      ..occlusionTexture = textures[2]
      ..metallicFactor = response.metallic
      ..roughnessFactor = response.roughness
      ..normalScale = normalScale * .75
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
