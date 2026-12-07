// Run manually: flutter test tool/animation/bake_reload_clips.dart
// The headless Flutter runner supplies dart:ui used by Scene's bone math.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'reload_clip_baker.dart';

void main() {
  test('Bake normalized reload clips from project choreography', () {
    final output = File('assets/animations/fps_reload.glb');
    output.parent.createSync(recursive: true);
    output.writeAsBytesSync(bakeReloadLibrary());
    expect(output.lengthSync(), greaterThan(0));
  });
}
