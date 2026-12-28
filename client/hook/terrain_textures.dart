import 'dart:io';

import 'package:flutter_scene/build_hooks.dart';
import 'package:hooks/hooks.dart';
import 'package:image/image.dart' as img;

/// Terrain is nonmetallic: AO fits in color alpha, roughness in normal alpha.
/// Six samplers preserve all three surfaces within Scene 0.25's GPU budget.
({img.Image color, img.Image normal}) packTerrainChannels(
  img.Image color,
  img.Image normal,
  img.Image arm,
) {
  if (normal.width != color.width ||
      normal.height != color.height ||
      arm.width != color.width ||
      arm.height != color.height) {
    throw ArgumentError('Terrain channel dimensions must match');
  }
  final packedColor = color.convert(numChannels: 4);
  final packedNormal = normal.convert(numChannels: 4);
  for (final pixel in arm) {
    packedColor.getPixel(pixel.x, pixel.y).a = pixel.r;
    packedNormal.getPixel(pixel.x, pixel.y).a = pixel.g;
  }
  return (color: packedColor, normal: packedNormal);
}

Map<String, TextureContent> buildTerrainTextures(
  BuildInput input,
  BuildOutputBuilder output,
) {
  final paths = <String, TextureContent>{};
  for (final name in [
    'gravelly_sand',
    'concrete_floor_02',
    'brown_mud_03',
    'rock_face',
    'snow_02',
  ]) {
    final sources = [
      for (final channel in ['albedo', 'normal', 'arm'])
        File.fromUri(
          input.packageRoot.resolve(
            'assets/resources/materials/$name/$channel.jpg',
          ),
        ),
    ];
    output.dependencies.addAll(sources.map((file) => file.uri));
    final colorPath = 'build/terrain_materials/$name/color.png';
    final normalPath = 'build/terrain_materials/$name/normal.png';
    final color = File.fromUri(input.packageRoot.resolve(colorPath));
    final normal = File.fromUri(input.packageRoot.resolve(normalPath));
    final hookFile = File.fromUri(
      input.packageRoot.resolve('hook/terrain_textures.dart'),
    );
    output.dependencies.add(hookFile.uri);
    final changed =
        !color.existsSync() ||
        !normal.existsSync() ||
        [...sources, hookFile].any(
          (file) =>
              file.lastModifiedSync().isAfter(color.lastModifiedSync()) ||
              file.lastModifiedSync().isAfter(normal.lastModifiedSync()),
        );
    if (changed) {
      img.Image decode(File file) =>
          img.decodeImage(file.readAsBytesSync()) ??
          (throw FormatException('Cannot decode ${file.path}'));
      final packed = packTerrainChannels(
        decode(sources[0]),
        decode(sources[1]),
        decode(sources[2]),
      );
      color.parent.createSync(recursive: true);
      color.writeAsBytesSync(img.encodePng(packed.color));
      normal.writeAsBytesSync(img.encodePng(packed.normal));
    }
    paths[colorPath] = TextureContent.color;
    paths[normalPath] = TextureContent.normal;
  }
  return paths;
}
