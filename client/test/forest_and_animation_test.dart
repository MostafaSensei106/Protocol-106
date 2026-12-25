import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/widgets.dart' hide Matrix4;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_scene/scene.dart';
import 'package:protocol106_client/features/training/game/detailed_weapon_rig.dart';
import 'package:protocol106_client/core/audio/game_audio.dart';
import 'package:protocol106_client/core/physics/kinematic_body.dart';
import 'package:protocol106_client/core/settings/settings_cubit.dart';
import 'package:protocol106_client/features/training/game/arena_layout.dart';
import 'package:protocol106_client/features/training/game/training_cubit.dart';
import 'package:protocol106_client/features/training/game/training_state.dart';
import 'package:protocol106_client/features/training/game/weapon_animation.dart';
import 'package:protocol106_client/features/training/game/weapon_state.dart';
import 'package:protocol106_client/features/training/presentation/training_hud.dart';
import 'package:vector_math/vector_math.dart' hide Colors;

void main() {
  test('Metric scaling preserves the importer mirror and a forward muzzle', () {
    final model =
        Node(
            name: 'import root',
            localTransform: Matrix4.diagonal3Values(1, 1, -1),
          )
          ..add(Node(name: 'GripR')..position = Vector3(0, 0, .3))
          ..add(Node(name: 'MuzzleSocket')..position = Vector3(0, 0, -.8));
    final basis = model.localTransform.clone();
    final rig = DetailedWeaponRig(model, 'm4a1', {
      'hip': {
        'pos': [.068, .144, -.052],
        'rot': [0, 0, 5],
        'boreRef': [0, -.1475, .055],
      },
    });
    expect(model.localTransform, basis);
    expect(rig.muzzle!.z, greaterThan(rig.grip!.z));
    expect(rig.frame.scale, Vector3.all(.5));
  });

  test('Open range has ground cover and no vegetation collision', () {
    final arena = ArenaLayout();
    expect(arena.boxes.where((box) => box.kind == ArenaBoxKind.wall), isEmpty);
    expect(arena.groundCover.plants.length, greaterThan(200));
    expect(
      arena.boxes.every((box) => box.size.x != .45 || box.size.z != .45),
      isTrue,
    );
  });

  test('Reusable motor steps up a curb and rejects a full-height obstacle', () {
    for (final obstacleHeight in [.2, 1.0]) {
      final body = KinematicBody(radius: .32, standingHeight: 1.75);
      final boxes = [
        CollisionBox(
          Vector3(0, obstacleHeight / 2, 1),
          Vector3(2, obstacleHeight, 1),
        ),
      ];
      for (var i = 0; i < 60; i++) {
        body.accelerate(Vector3(0, 0, 1), 4.6, 1 / 120);
        body.velocity.y -= 20 / 120;
        body.move(boxes, 1.75, 1 / 120);
      }
      if (obstacleHeight < .3) {
        expect(body.position.z, greaterThan(.6));
      } else {
        expect(body.position.z, lessThanOrEqualTo(.18 + 1e-6));
      }
    }
  });

  test(
    'Air steering preserves forward momentum and ground friction stops it',
    () {
      final body = KinematicBody(radius: .32, standingHeight: 1.75)
        ..grounded = false;
      body.velocity.z = 7;
      for (var i = 0; i < 60; i++) {
        body.accelerate(Vector3.zero(), 4.6, 1 / 120);
      }
      expect(body.velocity.z, 7);
      body.grounded = true;
      for (var i = 0; i < 60; i++) {
        body.accelerate(Vector3.zero(), 4.6, 1 / 120);
      }
      expect(body.velocity.z, 0);
    },
  );

  test(
    'Every detailed weapon contains its matching arms, gun and grip markers',
    () {
      for (final type in WeaponType.values.where(
        (type) => type != WeaponType.unarmed,
      )) {
        final bytes = File('assets/resources/models/${type.model}.glb')
            .readAsBytesSync();
        final header = ByteData.sublistView(bytes);
        final document = jsonDecode(
          utf8.decode(
            bytes.sublist(20, 20 + header.getUint32(12, Endian.little)),
          ),
        ) as Map<String, dynamic>;
        expect(document['meshes'], isNotEmpty, reason: type.name);
        expect(document['skins'], isNotEmpty, reason: type.name);
        for (final image in document['images'] as List) {
          expect(
            image['uri'],
            isNull,
            reason: '${type.name}: every texture must be embedded',
          );
          expect(image['bufferView'], isNotNull);
        }
        final nodes = (document['nodes'] as List)
            .map((dynamic node) => node['name'])
            .toSet();
        expect(nodes.contains('UpArm_L'), isTrue, reason: type.name);
        expect(nodes.contains('GripR'), isTrue, reason: type.name);
        expect(
          nodes.contains('Gun_${type.model.substring(3)}'),
          isTrue,
          reason: type.name,
        );
      }
    },
  );

  test(
    'Reload foley follows each weapon and pauses with the simulation',
    () async {
      for (final type in WeaponType.values.where(
        (type) => type != WeaponType.unarmed,
      )) {
        final game = TrainingCubit();
        final sounds = <SoundCue>[];
        game.onSound = sounds.add;
        game.start();
        game.weapon.switchTo(type, rounds: 1);
        game.reload();
        game.pause();
        game.advance(10);
        expect(sounds, isEmpty);
        game.start();
        for (var i = 0; i < 400; i++) {
          game.advance(1 / 120);
        }
        expect(sounds, reloadBeats(type).map((beat) => beat.cue).toList());
        expect(game.weapon.ammo, type.magazine);
        await game.close();
      }
    },
  );

  testWidgets('HUD stays transparent and hides the crosshair during ADS', (
    tester,
  ) async {
    await tester.pumpWidget(
      BlocProvider(
        create: (_) => SettingsCubit(),
        child: const Directionality(
          textDirection: TextDirection.ltr,
          child: TrainingHud(
            state: TrainingState(aiming: true),
            onPause: _noop,
          ),
        ),
      ),
    );
    expect(
      find.byType(Positioned).evaluate().any((element) {
        final box = element.widget as Positioned;
        return box.left == 0 &&
            box.right == 0 &&
            box.top == 0 &&
            box.bottom == 0;
      }),
      isFalse,
    );
    expect(find.byType(CustomPaint), findsNothing);
    expect(find.textContaining('WASD'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

void _noop() {}
