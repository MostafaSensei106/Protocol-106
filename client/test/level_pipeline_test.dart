import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:protocol106_client/core/levels/level_loader.dart';
import 'package:protocol106_client/core/levels/level_manifest.dart';
import 'package:protocol106_client/features/training/game/player_controller.dart';
import 'package:protocol106_client/features/training/game/training_cubit.dart';
import 'package:protocol106_client/features/training/game/training_state.dart';
import 'package:protocol106_client/features/training/game/weapon_state.dart';
import 'package:vector_math/vector_math.dart';

import '../tool/validate_level.dart' as validator;

const manifestPath = 'assets/maps/pipeline_lab/level.json';

Map<String, dynamic> source() =>
    jsonDecode(File(manifestPath).readAsStringSync()) as Map<String, dynamic>;
LevelManifest parse(Map<String, dynamic> json) =>
    LevelManifest.fromJson(json, manifestAsset: manifestPath);

class _Bundle extends CachingAssetBundle {
  final requested = <String>[];
  String? missing;

  @override
  Future<ByteData> load(String key) async {
    requested.add(key);
    if (key == missing) throw StateError('Not bundled');
    return ByteData.sublistView(await File(key).readAsBytes());
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'Original test package passes the same source validator used by authors',
    () async {
      await validator.validateLevelFile(manifestPath);
      final level = parse(source());
      expect(level.sceneAsset, 'assets/maps/pipeline_lab/level.glb');
      expect(level.spawns.first.position, Vector3(0, 0, -6));
      expect(level.spawns.last.yaw, closeTo(3.14159265, 1e-7));
      expect(level.colliders, hasLength(7));
      expect(level.buyZones.single.team, 'a');
      expect(level.lights.single.intensity, 5);
      expect(() => level.colliders.clear(), throwsUnsupportedError);
    },
  );

  test(
    'Authoring schema rejects wrong version, axes, units and unknown fields',
    () {
      for (final mutate in <void Function(Map<String, dynamic>)>[
        (j) => j['schemaVersion'] = 3,
        (j) => j['coordinates']['up'] = 'Z',
        (j) => j['coordinates']['unit'] = 'centimeters',
        (j) => j['coordinates']['forward'] = '-Z',
        (j) => j['bounds']['max'] = j['bounds']['min'],
        (j) => j['floorHeight'] = -5,
        (j) => j['spawns'] = [],
        (j) => j['spawnz'] = [],
        (j) => j['colliders'][0]['rotation'] = [0, 45, 0],
        (j) => j['id'] = 'another_map',
      ]) {
        final json = source();
        mutate(json);
        expect(() => parse(json), throwsFormatException);
      }
    },
  );

  test('Missing and malformed authoring data has field-specific errors', () {
    for (final entry in <(String, void Function(Map<String, dynamic>))>[
      ('spawns', (j) => j['spawns'] = 'wrong'),
      ('position', (j) => j['spawns'][0]['position'] = [0, 0]),
      ('finite', (j) => j['spawns'][0]['yawDegrees'] = double.nan),
      ('duplicate', (j) => j['spawns'][1]['id'] = j['spawns'][0]['id']),
      ('outside', (j) => j['spawns'][0]['position'] = [100, 0, 0]),
      ('outside', (j) => j['colliders'][0]['size'] = [200, .3, 20]),
      ('positive', (j) => j['colliders'][0]['size'] = [20, 0, 20]),
      ('team', (j) => j['buyZones'][0]['team'] = 'red'),
      ('weapon', (j) => j['pickups'][0]['weapon'] = 'unknown'),
      ('color', (j) => j['lights'][0]['color'] = [2, 0, 0]),
      ('moving', (j) => j['targets'][0]['moving'] = 'true'),
    ]) {
      final json = source();
      entry.$2(json);
      expect(
        () => parse(json),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains(entry.$1),
          ),
        ),
      );
    }
  });

  test('References cannot escape the package or load a remote asset', () {
    for (final value in [
      '../room.glb',
      '/room.glb',
      'https://host/room.glb',
      r'..\room.glb',
      '%2e%2e/room.glb',
      'room.gltf',
    ]) {
      final json = source()..['scene'] = value;
      expect(() => parse(json), throwsFormatException);
    }
  });

  test(
    'Loader preflights bundle assets and reports the missing reference',
    () async {
      final bundle = _Bundle();
      final level = await LevelLoader(bundle: bundle).load(manifestPath);
      expect(bundle.requested, [manifestPath, ...level.assets]);
      bundle.missing = level.sceneAsset;
      await expectLater(
        LevelLoader(bundle: bundle).load(manifestPath),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains(level.sceneAsset),
          ),
        ),
      );
    },
  );

  test(
    'Imported package drives collision, targets, pickups and player reset',
    () async {
      final game = TrainingCubit();
      addTearDown(game.close);
      final level = parse(source());
      game.configureLevel(level);
      expect(game.arena.groundCover.plants, isEmpty);
      expect(game.arena.boxes, hasLength(level.colliders.length));
      expect(
        game.targets.map((target) => target.position),
        level.targets.map((target) => target.position),
      );
      expect(game.pickups.map((pickup) => pickup.type), [
        WeaponType.rifle,
        WeaponType.pistol,
      ]);
      expect(game.player.position, level.spawns.first.position);
      game.start();
      game.input.forward = 1;
      for (var i = 0; i < 240; i++) {
        game.advance(1 / 60);
      }
      // The authored north wall stops the body before the bounds edge.
      expect(
        game.player.position.z,
        closeTo(9.5 - PlayerController.radius, .01),
      );
      expect(game.player.position.y, closeTo(level.floorHeight, 1e-6));
      game.reset();
      expect(game.player.position, level.spawns.first.position);
      expect(game.pickups, hasLength(2));
      expect(() => game.configureLevel(level), throwsStateError);
    },
  );

  test('Invalid spawn clearance fails before replacing the existing world', () {
    final game = TrainingCubit();
    addTearDown(game.close);
    final original = game.arena;
    final json = source();
    json['spawns'][0]['position'] = [3, 0, 2];
    expect(() => game.configureLevel(parse(json)), throwsFormatException);
    expect(game.arena, same(original));
    expect(game.level, isNull);
    expect(game.state.phase, GamePhase.ready);
    json['spawns'][0]['position'] = [9.9, 0, 0];
    expect(() => game.configureLevel(parse(json)), throwsFormatException);
  });

  test(
    'Authored spawn yaw and elevated floors survive reset and weapon drops',
    () {
      final json = source();
      json['spawns'] = [
        {
          'id': 'high_spawn',
          'position': [0, 3, -6],
          'yawDegrees': 90,
        },
      ];
      json['floorHeight'] = 3;
      json['colliders'] = [];
      json['navigation'] = {'points': [], 'links': []};
      final game = TrainingCubit()..configureLevel(parse(json));
      addTearDown(game.close);
      expect(game.player.yaw, closeTo(1.5707963, 1e-7));
      expect(game.player.mouse.visualYaw, game.player.yaw);
      game.start();
      game.advance(.1);
      expect(game.player.position.y, 3);
      game.drop();
      expect(game.pickups.last.position.y, closeTo(3.18, .0001));
      game.reset();
      expect(game.player.yaw, closeTo(1.5707963, 1e-7));
    },
  );

  test(
    'GLB preflight rejects truncated containers and unsupported external files',
    () {
      final bytes = File('assets/maps/pipeline_lab/level.glb')
          .readAsBytesSync();
      validator.validateGlb(bytes);
      expect(
        () => validator.validateGlb(
          Uint8List.sublistView(bytes, 0, bytes.length - 4),
        ),
        throwsFormatException,
      );
      final corrupt = Uint8List.fromList(bytes);
      corrupt[0] = 0;
      expect(() => validator.validateGlb(corrupt), throwsFormatException);
      final wrongChunk = Uint8List.fromList(bytes);
      ByteData.sublistView(wrongChunk).setUint32(16, 0x004e4942, Endian.little);
      expect(() => validator.validateGlb(wrongChunk), throwsFormatException);
      final jsonSize = ByteData.sublistView(bytes).getUint32(12, Endian.little);
      final binary = bytes.sublist(20 + jsonSize);
      for (final external in ['buffer', 'image']) {
        final document = jsonDecode(
          utf8.decode(bytes.sublist(20, 20 + jsonSize)),
        ) as Map<String, dynamic>;
        if (external == 'buffer') {
          document['buffers'][0]['uri'] = 'missing.bin';
        } else {
          document['images'] = [
            {'uri': 'missing.png'},
          ];
        }
        final payload = utf8.encode(jsonEncode(document));
        final padding = List.filled((-payload.length) % 4, 32);
        final header = ByteData(20)
          ..setUint32(0, 0x46546c67, Endian.little)
          ..setUint32(4, 2, Endian.little)
          ..setUint32(
            8,
            20 + payload.length + padding.length + binary.length,
            Endian.little,
          )
          ..setUint32(12, payload.length + padding.length, Endian.little)
          ..setUint32(16, 0x4e4f534a, Endian.little);
        final rewritten =
            (BytesBuilder()
                  ..add(header.buffer.asUint8List())
                  ..add(payload)
                  ..add(padding)
                  ..add(binary))
                .toBytes();
        expect(() => validator.validateGlb(rewritten), throwsFormatException);
      }
    },
  );

  test(
    'Render geometry and collision metadata agree across the Z reflection',
    () {
      final level = parse(source());
      final bytes = File(level.sceneAsset).readAsBytesSync();
      final jsonSize = ByteData.sublistView(bytes).getUint32(12, Endian.little);
      final document = jsonDecode(
        utf8.decode(bytes.sublist(20, 20 + jsonSize)),
      ) as Map<String, dynamic>;
      final nodes = document['nodes'] as List;
      for (final box in level.colliders) {
        final node = nodes.singleWhere((node) => node['name'] == box.id);
        final p = node['translation'] as List;
        expect(
          Vector3(
            (p[0] as num).toDouble(),
            (p[1] as num).toDouble(),
            -(p[2] as num).toDouble(),
          ),
          box.center,
        );
        final scale = node['scale'] as List? ?? [1, 1, 1];
        final meshNode = node['mesh'] != null
            ? node
            : nodes[(node['children'] as List).first as int];
        final primitive = document['meshes'][meshNode['mesh']]['primitives'][0];
        final accessor =
            document['accessors'][primitive['attributes']['POSITION']];
        for (var axis = 0; axis < 3; axis++) {
          final extent =
              ((accessor['max'][axis] as num) -
                  (accessor['min'][axis] as num)) *
              (scale[axis] as num);
          expect(extent, closeTo(box.size[axis], 1e-6));
        }
      }
    },
  );

  test('The package is registered in the real Flutter asset bundle', () async {
    final level = await LevelLoader().load(manifestPath);
    expect(level.id, 'pipeline_lab');
    expect(level.targets, hasLength(2));
  });
}
