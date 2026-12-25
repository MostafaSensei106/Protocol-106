import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:scene3d/src/fmat/fmat_parser.dart';

import '../hook/terrain_textures.dart';

void main() {
  test('terrain packs AO and roughness without changing color or normals', () {
    final color = img.Image(width: 2, height: 1, numChannels: 3)
      ..setPixelRgb(0, 0, 42, 99, 174)
      ..setPixelRgb(1, 0, 196, 11, 53);
    final normal = img.Image(width: 2, height: 1, numChannels: 3)
      ..setPixelRgb(0, 0, 128, 136, 253)
      ..setPixelRgb(1, 0, 119, 128, 255);
    final arm = img.Image(width: 2, height: 1, numChannels: 3)
      ..setPixelRgb(0, 0, 201, 77, 0)
      ..setPixelRgb(1, 0, 135, 218, 0);
    final packed = packTerrainChannels(color, normal, arm);
    final decodedColor = img.decodePng(img.encodePng(packed.color))!;
    final decodedNormal = img.decodePng(img.encodePng(packed.normal))!;
    for (var x = 0; x < 2; x++) {
      expect(decodedColor.getPixel(x, 0).toList(), [
        ...color.getPixel(x, 0).toList().take(3),
        arm.getPixel(x, 0).r,
      ]);
      expect(decodedNormal.getPixel(x, 0).toList(), [
        ...normal.getPixel(x, 0).toList().take(3),
        arm.getPixel(x, 0).g,
      ]);
    }
    expect(color.numChannels, 3);
    expect(normal.numChannels, 3);
    expect(
      () => packTerrainChannels(color, img.Image(width: 1, height: 1), arm),
      throwsArgumentError,
    );
  });

  test('all custom materials pass the new engine sampler budget checks', () {
    for (final file in Directory(
      'assets/shaders',
    ).listSync().whereType<File>().where((f) => f.path.endsWith('.fmat'))) {
      final material = parseFmat(file.readAsStringSync(), fileName: file.path);
      if (file.path.endsWith('terrain_blend.fmat')) {
        expect(material.samplerParameters.length, 6);
        expect(material.environmentLighting, isTrue);
      }
    }
  });
}
