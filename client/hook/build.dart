import 'package:flutter_scene/build_hooks.dart';
import 'package:hooks/hooks.dart';

void main(List<String> args) async {
  await build(args, (input, output) async {
    buildScenes(buildInput: input, buildOutput: output);
    await buildMaterials(buildInput: input, buildOutput: output);

    final textures = <String>[
      for (final material in [
        'concrete_floor_02',
        'forest_floor',
        'painted_plaster_wall',
        'blue_metal_plate',
        'plywood',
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
    textures.add('assets/resources/textures/tree_impostor.png');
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
      },
    );
  });
}
