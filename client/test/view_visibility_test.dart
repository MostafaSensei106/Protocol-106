import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart';
import 'package:protocol106_client/core/rendering/visible_instance.dart';
import 'package:protocol106_client/core/rendering/view_visibility.dart';
import 'package:protocol106_client/features/training/game/forest_layout.dart';

ViewVisibility view({
  double aspect = 16 / 9,
  double yaw = 0,
  double pitch = 0,
}) => ViewVisibility(
  eye: Vector3.zero(),
  forward: Vector3(
    math.sin(yaw) * math.cos(pitch),
    math.sin(pitch),
    math.cos(yaw) * math.cos(pitch),
  ),
  up: Vector3(0, 1, 0),
  verticalFov: math.pi / 2,
  aspect: aspect,
);

void main() {
  test('Hidden trees and inactive detail levels cannot cast shadows', () {
    final geometry = UnskinnedGeometry()
      ..setLocalBounds(Aabb3.minMax(Vector3.all(-1), Vector3.all(1)), null);
    final levels = List.generate(
      3,
      (_) => Node(mesh: Mesh(geometry, PhysicallyBasedMaterial())),
    );
    final root = Node();
    for (final node in levels) {
      root.add(node);
    }
    final tree = VisibleInstance(
      root: root,
      levels: levels,
      grass: false,
      yaw: 0,
    );
    tree.setLevel(1, shadow: true);
    expect(root.visible, isTrue);
    expect(levels.map((node) => node.visible), [false, true, false]);
    expect(levels.map((node) => node.shadowCastingMode), [
      ShadowCastingMode.off,
      ShadowCastingMode.on,
      ShadowCastingMode.off,
    ]);
    tree.setLevel(-1);
    expect(root.visible, isFalse);
    expect(levels.every((node) => !node.visible), isTrue);
    expect(
      levels.every((node) => node.shadowCastingMode == ShadowCastingMode.off),
      isTrue,
    );
    tree.setLevel(2);
    expect(levels.map((node) => node.visible), [false, false, true]);
    expect(
      levels.every((node) => node.shadowCastingMode == ShadowCastingMode.off),
      isTrue,
    );
  });
  test('Objects behind the camera and outside the field are rejected', () {
    final camera = view(aspect: 1);
    expect(camera.containsSphere(Vector3(0, 0, 10), 1, distance: 60), isTrue);
    for (final point in [
      Vector3(0, 0, -10),
      Vector3(20, 0, 10),
      Vector3(0, 20, 10),
    ]) {
      expect(camera.containsSphere(point, 1, distance: 60), isFalse);
    }
  });
  test(
    'A canopy crossing the edge stays visible even if its center is outside',
    () {
      final camera = view(aspect: 1);
      expect(
        camera.containsSphere(Vector3(10.5, 0, 10), 1, distance: 60),
        isTrue,
      );
      expect(
        camera.containsSphere(Vector3(12, 0, 10), .5, distance: 60),
        isFalse,
      );
    },
  );
  test(
    'Yaw, pitch, portrait aspect and draw distance change the visible set',
    () {
      expect(
        view(yaw: math.pi).containsSphere(Vector3(0, 0, -10), 1, distance: 60),
        isTrue,
      );
      expect(
        view(yaw: math.pi).containsSphere(Vector3(0, 0, 10), 1, distance: 60),
        isFalse,
      );
      expect(
        view(pitch: math.pi / 3)
            .containsSphere(Vector3(0, 10, 3), .5, distance: 60),
        isTrue,
      );
      expect(
        view(aspect: 1.8).containsSphere(Vector3(10, 0, 10), .2, distance: 60),
        isTrue,
      );
      expect(
        view(aspect: .56).containsSphere(Vector3(10, 0, 10), .2, distance: 60),
        isFalse,
      );
      expect(
        view().containsSphere(Vector3(0, 0, 80), 2, distance: 60),
        isFalse,
      );
    },
  );
  test('Detail selection is stable near thresholds and low quality avoids full meshes', () {
    expect(visibleDetail(.57, 0), 0);
    expect(visibleDetail(.57, 1), 1);
    expect(visibleDetail(.30, 2), 2);
    expect(visibleDetail(.30, 1), 1);
    expect(visibleDetail(2, 2), 0);
    expect(visibleDetail(2, 2, lowQuality: true), 1);
  });
  test(
    'Turning through the forest never submits trees wholly behind the view',
    () {
      final forest = ForestLayout();
      for (var angle = 0.0; angle < math.pi * 2; angle += math.pi / 8) {
        final camera = view(yaw: angle);
        var hidden = 0;
        for (final tree in forest.trees) {
          final center = tree.position + Vector3(0, tree.height / 2, 0);
          final visible = camera.containsSphere(
            center,
            tree.height * .75,
            distance: 64,
          );
          if (!visible) hidden++;
        }
        expect(hidden, greaterThan(forest.trees.length ~/ 3));
      }
    },
  );
}
