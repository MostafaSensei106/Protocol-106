import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_scene/scene.dart';
import 'package:flutter_scene/gpu.dart' as gpu;
import 'package:flutter_test/flutter_test.dart';
import 'package:protocol106_client/core/rendering/game_scene_space.dart';
import 'package:protocol106_client/features/training/game/training_cubit.dart';
import 'package:vector_math/vector_math.dart';

import '../tool/animation/source_rig.dart';

void expectVector(Vector3 actual, Vector3 expected) =>
    expect((actual - expected).length, lessThan(1e-5));

void main() {
  test('mouse look, strafing and picking agree with the rendered camera', () {
    final game = TrainingCubit();
    addTearDown(game.close);
    for (final yaw in [0.0, .7, math.pi / 2, math.pi, -2.4]) {
      game.player
        ..yaw = yaw
        ..pitch = .3;
      game.player.mouse.stepVisual(0, smooth: false);
      final camera = GameSceneSpace.camera(
        eye: game.renderEye,
        direction: game.renderAimForward(smooth: false),
        up: Vector3(0, 1, 0),
        fovRadiansY: math.pi / 3,
      );
      final forward = (camera.target - camera.position).normalized();
      expectVector(camera.position, GameSceneSpace.reflect(game.renderEye));
      expectVector(
        forward,
        GameSceneSpace.reflect(game.renderAimForward(smooth: false)),
      );
      expectVector(
        camera.horizontalRight,
        GameSceneSpace.reflect(game.player.right),
      );
      final ray = GameSceneSpace.ray(game.player.eye, game.player.forward);
      expectVector(ray.origin, camera.position);
      expectVector(ray.direction, forward);
      game.player.look(10, 0, .001);
      final turned = GameSceneSpace.reflect(game.player.forward);
      expect((turned - forward).dot(camera.right), greaterThan(0));
    }
  });

  test(
    'viewmodel offsets and every imported muzzle stay in front of the camera',
    () {
      final rigs = [
        'm4a1',
        'm1911',
        'scarl',
        'mp5a5',
        'shotgun',
        'm24',
      ].map(sourceRig).toList();
      final scene = Node(localTransform: GameSceneSpace.reflection);
      final view = Node();
      scene.add(view);
      for (final rig in rigs) {
        final pose = Node()
          ..position = rig.hipPosition
          ..rotation = rig.hipRotation
          ..add(rig.frame);
        view.add(pose);
        for (final yaw in [0.0, .9, math.pi, -1.4]) {
          final direction = Vector3(
            math.sin(yaw),
            .2,
            math.cos(yaw),
          ).normalized();
          final camera = GameSceneSpace.camera(
            eye: Vector3(2, 1.6, -5),
            direction: direction,
            up: Vector3(0, 1, 0),
            fovRadiansY: math.pi / 3,
          );
          view.localTransform = GameSceneSpace.viewmodelTransform(camera);
          final forward = (camera.target - camera.position).normalized();
          expect(
            (rig.muzzle! - rig.grip!).dot(forward),
            greaterThan(0),
            reason: rig.id,
          );
          expect(
            (rig.muzzle! - camera.position).dot(forward),
            greaterThan(0),
            reason: rig.id,
          );
          final rightOffset =
              view.globalTransform.transform3(Vector3(.2, 0, 0)) -
              camera.position;
          expectVector(rightOffset, camera.right * .2);
        }
        view.remove(pose);
      }
    },
  );

  test(
    'raw glTF transforms and legacy colliders meet in the same scene space',
    () {
      final scene = Node(localTransform: GameSceneSpace.reflection);
      final imported = Node()
        ..add(Node(name: 'authored')..position = Vector3(2, 1, -6));
      final model = GameSceneSpace.imported(imported);
      scene.add(model);
      final collider = Node(name: 'legacy collider')
        ..position = Vector3(2, 1, 6);
      scene.add(collider);
      expectVector(
        model.children.single.globalTransform.getTranslation(),
        collider.globalTransform.getTranslation(),
      );
      expectVector(
        model.children.single.globalTransform.getTranslation(),
        Vector3(2, 1, -6),
      );
    },
  );

  test('picking finds a displayed pickup at its simulation position', () {
    final scene = Node(localTransform: GameSceneSpace.reflection);
    final pickup = Node(
      name: 'pickup',
      mesh: Mesh(_PickupFace(), PhysicallyBasedMaterial()),
    )..position = Vector3(2, 1, 6);
    scene.add(pickup);
    final hit = raycastNode(
      scene,
      GameSceneSpace.ray(Vector3(2, 1, 2), Vector3(0, 0, 1)),
      maxDistance: 5,
    );
    expect(hit?.node, same(pickup));
    expect(hit!.distance, closeTo(3.5, 1e-5));
    expectVector(hit.worldPoint, Vector3(2, 1, -5.5));
  });
}

// CPU fixture for the engine's real picking path, without uploading buffers.
class _PickupFace extends UnskinnedGeometry {
  @override
  get cpuMeshData => (
    vertices: null,
    positions: Float32List.fromList([-.5, -.5, -.5, .5, -.5, -.5, 0, .5, -.5]),
    texCoords: null,
    indices: null,
    indexType: gpu.IndexType.int16,
    vertexCount: 3,
    indexCount: 0,
  );
}
