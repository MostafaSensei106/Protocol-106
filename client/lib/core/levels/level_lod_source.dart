import 'level_manifest.dart';

/// Source preflight shares the runtime's deliberately narrow static LOD contract.
void validateLevelLodSource(
  Map<String, dynamic> gltf,
  List<LevelLodGroup> groups,
) {
  if (groups.isEmpty) return;
  final nodes = gltf['nodes'] as List? ?? [];
  final meshes = gltf['meshes'] as List? ?? [];
  final parents = <int, int>{};
  for (var i = 0; i < nodes.length; i++) {
    for (final child in nodes[i]['children'] as List? ?? []) {
      if (child is! int ||
          child < 0 ||
          child >= nodes.length ||
          parents.containsKey(child)) {
        throw const FormatException('LOD source: invalid node hierarchy');
      }
      parents[child] = i;
    }
  }
  for (final group in groups) {
    int? first;
    List<dynamic>? transform;
    for (final level in group.levels) {
      final matches = [
        for (var i = 0; i < nodes.length; i++)
          if (nodes[i]['name'] == level.node) i,
      ];
      if (matches.length != 1) {
        throw FormatException(
          'lodGroups.${group.id}: missing or ambiguous node ${level.node}',
        );
      }
      final index = matches.single;
      final node = nodes[index] as Map;
      final mesh = node['mesh'];
      if (mesh is! int ||
          mesh < 0 ||
          mesh >= meshes.length ||
          node['skin'] != null ||
          (node['children'] as List? ?? []).isNotEmpty ||
          (meshes[mesh]['primitives'] as List? ?? []).length != 1 ||
          node['weights'] != null ||
          meshes[mesh]['weights'] != null ||
          meshes[mesh]['primitives'][0]['targets'] != null) {
        throw FormatException(
          'lodGroups.${group.id}: variants must be static single-primitive leaf meshes',
        );
      }
      final current =
          node['matrix'] as List? ??
          [
            ...node['translation'] as List? ?? [0, 0, 0],
            ...node['rotation'] as List? ?? [0, 0, 0, 1],
            ...node['scale'] as List? ?? [1, 1, 1],
          ];
      if (first != null &&
          (parents[first] != parents[index] ||
              transform!.length != current.length ||
              List.generate(
                current.length,
                (i) => transform![i] != current[i],
              ).contains(true))) {
        throw FormatException(
          'lodGroups.${group.id}: variants must share a parent and local transform',
        );
      }
      first ??= index;
      transform ??= current;
      for (final animation in gltf['animations'] as List? ?? []) {
        for (final channel in animation['channels'] as List? ?? []) {
          if (channel['target']?['node'] == index) {
            throw FormatException(
              'lodGroups.${group.id}: animated variants are unsupported',
            );
          }
        }
      }
    }
  }
}
