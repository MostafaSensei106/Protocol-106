import '../rendering/surface_profiles.dart';

/// Library overrides require authored UV0 and tangent frames for normal maps.
void validateLevelMaterialSource(Map<String, dynamic> gltf) {
  final materials = gltf['materials'] as List? ?? [];
  final accessors = gltf['accessors'] as List? ?? [];
  for (final mesh in gltf['meshes'] as List? ?? []) {
    for (final primitive in mesh['primitives'] as List? ?? []) {
      final index = primitive['material'];
      if (index == null) continue;
      if (index is! int || index < 0 || index >= materials.length) {
        throw const FormatException(
          'materials: invalid primitive material reference',
        );
      }
      final material = materials[index] as Map;
      final name = material['name'] ?? '';
      if (name is! String || !name.startsWith('p106_')) continue;
      if (SurfaceProfile.fromMaterialName(name) == null ||
          (material['alphaMode'] ?? 'OPAQUE') != 'OPAQUE') {
        throw FormatException(
          '$name: expected a supported opaque surface library material',
        );
      }
      final attrs = primitive['attributes'] as Map? ?? {};
      int? count;
      for (final (key, type) in [
        ('POSITION', 'VEC3'),
        ('NORMAL', 'VEC3'),
        ('TEXCOORD_0', 'VEC2'),
        ('TANGENT', 'VEC4'),
      ]) {
        final accessor = attrs[key];
        if (accessor is! int || accessor < 0 || accessor >= accessors.length) {
          throw FormatException(
            '$name: $key is required; export UV0, normals and tangents',
          );
        }
        final stream = accessors[accessor] as Map;
        if (stream['type'] != type ||
            stream['count'] is! int ||
            stream['count'] <= 0 ||
            (count != null && stream['count'] != count)) {
          throw FormatException('$name: invalid or mismatched $key accessor');
        }
        count ??= stream['count'] as int;
      }
    }
  }
}
