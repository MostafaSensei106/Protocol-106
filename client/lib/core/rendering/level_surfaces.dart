import 'package:flutter_scene/scene.dart';

import 'surface_profiles.dart';

int bindLevelSurfaces(Node root, Map<SurfaceProfile, Material> library) {
  var bound = 0;
  for (final node in root.meshNodes) {
    for (final primitive in node.mesh!.primitives) {
      final name = primitive.material.name;
      if (!name.startsWith('p106_')) continue;
      final profile = SurfaceProfile.fromMaterialName(name);
      if (profile == null || !library.containsKey(profile)) {
        throw FormatException('Unknown level surface material $name');
      }
      primitive.material = library[profile]!;
      bound++;
    }
  }
  return bound;
}
