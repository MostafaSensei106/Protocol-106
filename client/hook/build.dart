import 'package:flutter_scene/build_hooks.dart';
import 'package:hooks/hooks.dart';

import 'terrain_textures.dart';

void main(List<String> args) async {
  await build(args, (input, output) async {
    buildScenes(buildInput: input, buildOutput: output);
    await buildMaterials(
      buildInput: input,
      buildOutput: output,
      materials: const [
        'assets/shaders/coastal_landscape.fmat',
        'assets/shaders/coastal_water.fmat',
        'assets/shaders/shore_foam.fmat',
        'assets/shaders/fft_water.fmat',
        'assets/shaders/terrain_blend.fmat',
        'assets/shaders/weather_sky.fmat',
      ],
    );

    await buildTargetShaderBundleJson(
      buildInput: input,
      buildOutput: output,
      manifestFileName: 'assets/shaders/lighting.shaderbundle.json',
      glesLanguageVersion: 300,
    );

    final terrainTextures = buildTerrainTextures(input, output);
    final textures = <String>[
      'assets/resources/environment/coastal_sky.jpg',
      ...terrainTextures.keys,
      for (final material in [
        'concrete_floor_02',
        'forest_floor',
        'gravelly_sand',
        'brown_mud_03',
        'painted_plaster_wall',
        'blue_metal_plate',
        'plywood',
        'concrete_wall_009',
        'metal_plate',
        'rock_face',
        'asphalt_02',
        'corrugated_iron',
        'painted_metal_shutter',
        'rusty_metal_02',
        'wooden_planks',
        'factory_brick',
        'rubber_tiles',
        'snow_02',
      ])
        for (final channel in ['albedo', 'normal', 'arm'])
          'assets/resources/materials/$material/$channel.jpg',
      for (final sprite in [
        'muzzle_02',
        'smoke_04',
        'spark_01',
        'smoke_volume',
      ])
        'assets/resources/particles/$sprite.png',
    ];
    textures.add('assets/resources/materials/forest_floor/albedo_macro.jpg');
    buildTextures(
      buildInput: input,
      buildOutput: output,
      textures: textures,
      contents: {
        for (final path in textures)
          path: path.endsWith('/normal.jpg')
              ? TextureContent.normal
              : path.endsWith('/arm.jpg')
              ? TextureContent.data
              : TextureContent.color,
        ...terrainTextures,
      },
    );
  });
}
