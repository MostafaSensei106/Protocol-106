import 'package:flutter_scene/scene.dart';

import 'level_manifest.dart';

/// Bind static, single-primitive sibling variants to Scene's own LOD renderer.
void bindLevelLods(Node root, List<LevelLodGroup> groups) {
  final named = <String, List<Node>>{};
  void visit(Node node) {
    named.putIfAbsent(node.name, () => []).add(node);
    for (final child in node.children) {
      visit(child);
    }
  }

  visit(root);
  final prepared =
      <
        ({
          Node host,
          List<Node> nodes,
          List<LodLevel> levels,
          double hysteresis,
        })
      >[];
  for (final group in groups) {
    final nodes = <Node>[];
    final levels = <LodLevel>[];
    for (final variant in group.levels) {
      final matches = named[variant.node] ?? [];
      if (matches.length != 1) {
        throw FormatException(
          'lodGroups.${group.id}: expected unique node ${variant.node}',
        );
      }
      final node = matches.single;
      final mesh = node.mesh;
      if (mesh == null ||
          mesh.primitives.length != 1 ||
          node.children.isNotEmpty ||
          node.skin != null) {
        throw FormatException(
          'lodGroups.${group.id}: ${variant.node} must be a static single-primitive leaf mesh',
        );
      }
      if (nodes.isNotEmpty) {
        final first = nodes.first;
        if (!identical(first.parent, node.parent) ||
            List.generate(
              16,
              (i) =>
                  (first.localTransform[i] - node.localTransform[i]).abs() >
                  1e-5,
            ).contains(true)) {
          throw FormatException(
            'lodGroups.${group.id}: variants must share a parent and local transform',
          );
        }
      }
      final primitive = mesh.primitives.single;
      levels.add(
        LodLevel(
          geometry: primitive.geometry,
          material: primitive.material,
          screenSize: variant.screenSize,
        ),
      );
      nodes.add(node);
    }
    prepared.add((
      host: nodes.first,
      nodes: nodes,
      levels: levels,
      hysteresis: group.hysteresis,
    ));
  }
  // Validate every group before changing any imported mesh.
  for (final group in prepared) {
    for (final node in group.nodes) {
      node.mesh = null;
    }
    group.host.addComponent(
      LodComponent(group.levels, hysteresis: group.hysteresis),
    );
  }
}
