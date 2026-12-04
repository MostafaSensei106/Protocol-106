import 'dart:convert';
import 'dart:io';

import 'package:flutter_scene/scene.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:protocol106_client/core/levels/level_collision.dart';
import 'package:protocol106_client/core/levels/level_lod.dart';
import 'package:protocol106_client/core/levels/level_lod_source.dart';
import 'package:protocol106_client/core/levels/level_manifest.dart';
import 'package:protocol106_client/core/levels/level_regions.dart';
import 'package:protocol106_client/features/training/game/training_cubit.dart';
import 'package:vector_math/vector_math.dart';

import '../tool/validate_level.dart' as validator;

const _asset = 'assets/maps/pipeline_lab/level.json';
Map<String, dynamic> _json() =>
    jsonDecode(File(_asset).readAsStringSync()) as Map<String, dynamic>;
LevelManifest _parse(Map<String, dynamic> value) =>
    LevelManifest.fromJson(value, manifestAsset: _asset);
LevelMetadata _regions({
  List<LevelTrigger> triggers = const [],
  List<LevelAudioZone> audio = const [],
}) => LevelMetadata(
  audioZones: audio,
  triggers: triggers,
  navPoints: [],
  navLinks: [],
  lodGroups: [],
);
LevelTrigger _trigger({bool once = false}) => (
  id: 'thin',
  center: Vector3(0, 1, 0),
  size: Vector3(2, 2, .02),
  event: 'test.crossing',
  message: '',
  once: once,
);
List<LevelTriggerEvent> _at(LevelRegionTracker tracker, double z) =>
    tracker.advance(
      Vector3(0, 0, z),
      listener: Vector3(0, 1.6, z),
      radius: .32,
      height: 1.75,
    );

void main() {
  test('Version 2 reads complete metadata; version 1 remains compatible', () {
    final source = _json();
    final level = _parse(source);
    expect(level.metadata.audioZones, hasLength(1));
    expect(level.metadata.triggers, hasLength(2));
    expect(level.metadata.navPoints, hasLength(3));
    expect(level.metadata.navLinks, hasLength(2));
    expect(level.metadata.lodGroups.single.levels, hasLength(2));
    expect(level.assets, contains('assets/maps/pipeline_lab/ambience.wav'));
    source['schemaVersion'] = 1;
    expect(() => _parse(source), throwsFormatException);
    for (final key in ['audioZones', 'triggers', 'navigation', 'lodGroups']) {
      source.remove(key);
    }
    expect(_parse(source).metadata.audioZones, isEmpty);
    expect(_parse(source).metadata.triggers, isEmpty);
  });

  test(
    'Invalid zone, event, navigation and LOD authoring fails with context',
    () {
      for (final mutation in <void Function(Map<String, dynamic>)>[
        (j) => j['audioZones'][0]['volume'] = 2,
        (j) => j['audioZones'][0]['priority'] = .5,
        (j) => j['audioZones'][0]['asset'] = 'https://example.org/a.wav',
        (j) => j['audioZones'][0]['asset'] = 'assets/../a.wav',
        (j) => j['triggers'][0]['event'] = 'Invalid Event',
        (j) => j['triggers'][0]['once'] = 'false',
        (j) => j['triggers'][0]['id'] = j['audioZones'][0]['id'],
        (j) => j['navigation']['links'][0]['to'] = 'missing',
        (j) => j['navigation']['links'][0]['to'] = 'nav_start',
        (j) => j['navigation']['links'].add({
          'from': 'nav_mid',
          'to': 'nav_start',
        }),
        (j) => j['lodGroups'][0]['levels'][1]['screenSize'] = .2,
        (j) => j['lodGroups'][0]['levels'][1]['node'] = 'cover_lod0',
        (j) => j['lodGroups'][0]['hysteresis'] = double.infinity,
      ]) {
        final json = _json();
        mutation(json);
        expect(
          () => _parse(json),
          throwsA(
            isA<FormatException>().having(
              (e) => e.message,
              'context',
              isNotEmpty,
            ),
          ),
        );
      }
    },
  );

  test(
    'Navigation rejects points in cover, floating points and blocked links',
    () {
      for (final point in [
        [3, 0, 2],
        [0, 1, 0],
      ]) {
        final json = _json();
        json['navigation']['points'][1]['position'] = point;
        expect(
          () => validateLevelClearance(_parse(json), radius: .32, height: 1.75),
          throwsFormatException,
        );
      }
      final json = _json();
      json['navigation'] = {
        'points': [
          {
            'id': 'west_point',
            'position': [0, 0, 2],
          },
          {
            'id': 'east_point',
            'position': [6, 0, 2],
          },
        ],
        'links': [
          {'from': 'west_point', 'to': 'east_point'},
        ],
      };
      expect(
        () => validateLevelClearance(_parse(json), radius: .32, height: 1.75),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('crosses collider cover'),
          ),
        ),
      );
    },
  );

  test(
    'Thin triggers emit enter and exit even when crossed in a single step',
    () {
      final tracker = LevelRegionTracker(_regions(triggers: [_trigger()]));
      expect(_at(tracker, -2), isEmpty);
      expect(_at(tracker, 2).map((e) => e.entering), [true, false]);
      expect(_at(tracker, 2), isEmpty);
      expect(_at(tracker, -2).map((e) => e.entering), [true, false]);
    },
  );

  test('Once triggers remain active until exit, then rearm only on reset', () {
    final tracker = LevelRegionTracker(
      _regions(triggers: [_trigger(once: true)]),
    );
    expect(_at(tracker, 0).map((e) => e.entering), [true]);
    expect(_at(tracker, 0), isEmpty);
    expect(_at(tracker, 2).map((e) => e.entering), [false]);
    expect(_at(tracker, 0), isEmpty);
    tracker.reset();
    expect(_at(tracker, 0).map((e) => e.entering), [true]);
  });

  test(
    'Audio selection uses listener position, priority and stable ID ties',
    () {
      LevelAudioZone zone(String id, int priority) => (
        id: id,
        center: Vector3(0, 1, 0),
        size: Vector3(4, 2, 4),
        asset: 'assets/test.wav',
        volume: .5,
        priority: priority,
      );
      final tracker = LevelRegionTracker(
        _regions(audio: [zone('z', 1), zone('b', 2), zone('a', 2)]),
      );
      _at(tracker, 0);
      expect(tracker.activeAudioZone?.id, 'a');
      tracker.advance(
        Vector3.zero(),
        listener: Vector3(0, 3, 0),
        radius: .32,
        height: 1.75,
      );
      expect(tracker.activeAudioZone, isNull);
      _at(tracker, 0);
      tracker.reset();
      expect(tracker.activeAudioZone, isNull);
    },
  );

  test(
    'Training consumes events and ambient regions only while simulating',
    () {
      final game = TrainingCubit()..configureLevel(_parse(_json()));
      addTearDown(game.close);
      final events = <LevelTriggerEvent>[];
      game.onLevelTrigger = events.add;
      game.start();
      game.advance(1 / 60);
      expect(events.single.trigger.id, 'welcome');
      expect(game.state.notice, contains('PIPELINE LAB'));
      expect(game.regions?.activeAudioZone?.id, 'room_ambience');
      game.advance(1 / 60);
      expect(events, hasLength(1));
      game.pause();
      game.advance(1);
      expect(events, hasLength(1));
      game.start();
      game.player.position.z = -3;
      game.advance(1 / 60);
      expect(events.last.entering, isFalse);
      expect(game.state.notice, isEmpty);
      game.reset();
      game.advance(1 / 60);
      expect(events.last.entering, isTrue);
    },
  );

  Node model() {
    final parent = Node(name: 'cover');
    for (final name in ['cover_lod0', 'cover_lod1']) {
      parent.add(
        Node(
          name: name,
          mesh: Mesh(
            UnskinnedGeometry()..setLocalBounds(
              Aabb3.minMax(Vector3.all(-.5), Vector3.all(.5)),
              null,
            ),
            PhysicallyBasedMaterial(),
          ),
        ),
      );
    }
    return Node(name: 'root')..add(parent);
  }

  test('Imported static siblings bind to one engine LOD component', () {
    final root = model();
    final high = root.getChildByName('cover_lod0')!,
        low = root.getChildByName('cover_lod1')!;
    final geometry = high.mesh!.primitives.single.geometry;
    bindLevelLods(root, _parse(_json()).metadata.lodGroups);
    final component = high.getComponent<LodComponent>();
    expect(component, isNotNull);
    expect(component!.levels.first.geometry, same(geometry));
    expect(component.levels.map((v) => v.screenSize), [.15, 0]);
    expect(low.mesh, isNull);
  });

  test(
    'Missing LOD nodes or mismatched transforms fail before mesh mutation',
    () {
      for (final missing in [false, true]) {
        final root = model();
        final high = root.getChildByName('cover_lod0')!,
            low = root.getChildByName('cover_lod1')!;
        final original = high.mesh;
        if (missing) {
          low.name = 'missing';
        } else {
          low.position = Vector3(1, 0, 0);
        }
        expect(
          () => bindLevelLods(root, _parse(_json()).metadata.lodGroups),
          throwsFormatException,
        );
        expect(high.mesh, same(original));
        expect(high.getComponent<LodComponent>(), isNull);
      }
    },
  );

  test(
    'Source LOD validation rejects missing, animated or displaced variants',
    () {
      final level = _parse(_json());
      for (final type in ['missing', 'animated', 'transform', 'material']) {
        final doc = validator.validateGlb(
          File(level.sceneAsset).readAsBytesSync(),
        );
        final nodes = doc['nodes'] as List;
        final index = nodes.indexWhere((node) => node['name'] == 'cover_lod1');
        if (type == 'missing') nodes[index]['name'] = 'missing';
        if (type == 'transform') nodes[index]['translation'] = [1, 0, 0];
        if (type == 'animated') {
          doc['animations'] = [
            {
              'channels': [
                {
                  'target': {'node': index, 'path': 'translation'},
                },
              ],
            },
          ];
        }
        if (type == 'material') {
          final primitives =
              doc['meshes'][nodes[index]['mesh']]['primitives'] as List;
          primitives.add(primitives.first);
        }
        expect(
          () => validateLevelLodSource(doc, level.metadata.lodGroups),
          throwsFormatException,
        );
      }
    },
  );
}
