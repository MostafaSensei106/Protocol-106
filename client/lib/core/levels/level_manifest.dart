import 'package:vector_math/vector_math.dart';

part 'level_metadata.dart';

typedef LevelSpawn = ({String id, String team, Vector3 position, double yaw});
typedef LevelBox = ({String id, Vector3 center, Vector3 size});
typedef LevelBuyZone = ({String id, String team, Vector3 center, Vector3 size});
typedef LevelTarget = ({String id, Vector3 position, bool moving});
typedef LevelPickup = ({String id, String weapon, Vector3 position});
typedef LevelLight = ({
  String id,
  Vector3 position,
  Vector3 color,
  double intensity,
});

/// Manifests describe simulation Y-up metres with +Z forward.
/// GameSceneSpace converts this legacy basis to Scene's right-handed world.
class LevelManifest {
  LevelManifest._({
    required this.id,
    required this.name,
    required this.sceneAsset,
    required this.environmentAsset,
    required this.min,
    required this.max,
    required this.floorHeight,
    required this.northYaw,
    required this.spawns,
    required this.colliders,
    required this.buyZones,
    required this.targets,
    required this.pickups,
    required this.lights,
    required this.metadata,
  });

  final String id, name, sceneAsset;
  final String? environmentAsset;
  final Vector3 min, max;
  final double floorHeight, northYaw;
  final List<LevelSpawn> spawns;
  final List<LevelBox> colliders;
  final List<LevelBuyZone> buyZones;
  final List<LevelTarget> targets;
  final List<LevelPickup> pickups;
  final List<LevelLight> lights;
  final LevelMetadata metadata;

  static const weaponIds = {
    'rifle',
    'pistol',
    'carbine',
    'smg',
    'shotgun',
    'sniper',
  };

  Iterable<String> get assets sync* {
    yield sceneAsset;
    if (environmentAsset case final path?) yield path;
    for (final zone in metadata.audioZones) {
      yield zone.asset;
    }
  }

  factory LevelManifest.fromJson(
    Object? json, {
    required String manifestAsset,
  }) {
    if (!RegExp(r'^assets/maps/[a-z0-9_-]+/level\.json$')
        .hasMatch(manifestAsset)) {
      throw const FormatException(
        'manifest: expected assets/maps/<id>/level.json',
      );
    }
    final root = _object(json, 'level', {
      'schemaVersion',
      'id',
      'name',
      'coordinates',
      'scene',
      'environment',
      'bounds',
      'floorHeight',
      'northYawDegrees',
      'spawns',
      'colliders',
      'buyZones',
      'targets',
      'pickups',
      'lights',
      if (json is Map && json['schemaVersion'] == 2) ...{
        'audioZones',
        'triggers',
        'navigation',
        'lodGroups',
      },
    });
    if (root['schemaVersion'] != 1 && root['schemaVersion'] != 2) {
      throw const FormatException(
        'schemaVersion: only versions 1 and 2 are supported',
      );
    }
    final id = _text(root['id'], 'id');
    if (manifestAsset != 'assets/maps/$id/level.json') {
      throw const FormatException('id: must match the level directory');
    }
    final coordinates = _object(root['coordinates'], 'coordinates', {
      'up',
      'unit',
      'forward',
    });
    if (coordinates['up'] != 'Y' ||
        coordinates['unit'] != 'meters' ||
        coordinates['forward'] != '+Z') {
      throw const FormatException(
        'coordinates: expected Y up, meters, +Z forward',
      );
    }
    final bounds = _object(root['bounds'], 'bounds', {'min', 'max'});
    final min = _vector(bounds['min'], 'bounds.min');
    final max = _vector(bounds['max'], 'bounds.max');
    if (List.generate(3, (i) => max[i] <= min[i]).contains(true)) {
      throw const FormatException('bounds: max must exceed min on every axis');
    }
    if (max.x - min.x < 2 || max.z - min.z < 2) {
      throw const FormatException(
        'bounds: horizontal dimensions must be at least 2 meters',
      );
    }
    final floor = _number(root['floorHeight'], 'floorHeight');
    if (floor < min.y || floor > max.y) {
      throw const FormatException('floorHeight: outside bounds');
    }
    Vector3 point(Object? value, String path) {
      final p = _vector(value, path);
      for (var i = 0; i < 3; i++) {
        if (p[i] < min[i] || p[i] > max[i]) {
          throw FormatException('$path: outside level bounds');
        }
      }
      return p;
    }

    final ids = <String>{};
    String objectId(Map<String, dynamic> item, String path) {
      final id = _text(item['id'], '$path.id');
      if (!ids.add(id)) throw FormatException('$path.id: duplicate ID $id');
      return id;
    }

    Vector3 boxSize(Map<String, dynamic> item, String path, Vector3 center) {
      final size = _vector(item['size'], '$path.size');
      for (var i = 0; i < 3; i++) {
        if (size[i] <= 0) throw FormatException('$path.size: must be positive');
        if (center[i] - size[i] / 2 < min[i] - 1e-5 ||
            center[i] + size[i] / 2 > max[i] + 1e-5) {
          throw FormatException('$path: box extends outside level bounds');
        }
      }
      return size;
    }

    String team(Map<String, dynamic> item, String path) {
      final value = item['team'] ?? 'neutral';
      if (!{'neutral', 'a', 'b'}.contains(value)) {
        throw FormatException('$path.team: expected neutral, a or b');
      }
      return value as String;
    }

    final spawns = <LevelSpawn>[];
    for (final (i, value) in _list(root['spawns'], 'spawns').indexed) {
      final path = 'spawns[$i]';
      final item = _object(value, path, {
        'id',
        'team',
        'position',
        'yawDegrees',
      });
      final position = point(item['position'], '$path.position');
      if (position.y < floor - 1e-5) {
        throw FormatException('$path.position: below floorHeight');
      }
      spawns.add((
        id: objectId(item, path),
        team: team(item, path),
        position: position,
        yaw:
            _number(item['yawDegrees'] ?? 0, '$path.yawDegrees') *
            degrees2Radians,
      ));
    }
    if (spawns.isEmpty) {
      throw const FormatException('spawns: at least one is required');
    }
    final colliders = <LevelBox>[];
    for (final (i, value) in _list(root['colliders'], 'colliders').indexed) {
      final path = 'colliders[$i]';
      final item = _object(value, path, {'id', 'center', 'size'});
      final center = point(item['center'], '$path.center');
      colliders.add((
        id: objectId(item, path),
        center: center,
        size: boxSize(item, path, center),
      ));
    }
    final zones = <LevelBuyZone>[];
    for (final (i, value) in _list(
      root['buyZones'] ?? [],
      'buyZones',
    ).indexed) {
      final path = 'buyZones[$i]';
      final item = _object(value, path, {'id', 'team', 'center', 'size'});
      final center = point(item['center'], '$path.center');
      zones.add((
        id: objectId(item, path),
        team: team(item, path),
        center: center,
        size: boxSize(item, path, center),
      ));
    }
    final targets = <LevelTarget>[];
    for (final (i, value) in _list(root['targets'] ?? [], 'targets').indexed) {
      final path = 'targets[$i]';
      final item = _object(value, path, {'id', 'position', 'moving'});
      if (item['moving'] != null && item['moving'] is! bool) {
        throw FormatException('$path.moving: expected boolean');
      }
      final position = point(item['position'], '$path.position');
      if (item['moving'] == true &&
          (position.x - 1.5 < min.x || position.x + 1.5 > max.x)) {
        throw FormatException('$path: moving target leaves level bounds');
      }
      targets.add((
        id: objectId(item, path),
        position: position,
        moving: item['moving'] == true,
      ));
    }
    final pickups = <LevelPickup>[];
    for (final (i, value) in _list(root['pickups'] ?? [], 'pickups').indexed) {
      final path = 'pickups[$i]';
      final item = _object(value, path, {'id', 'weapon', 'position'});
      final weapon = _text(item['weapon'], '$path.weapon');
      if (!weaponIds.contains(weapon)) {
        throw FormatException('$path.weapon: unsupported $weapon');
      }
      pickups.add((
        id: objectId(item, path),
        weapon: weapon,
        position: point(item['position'], '$path.position'),
      ));
    }
    final lights = <LevelLight>[];
    for (final (i, value) in _list(root['lights'] ?? [], 'lights').indexed) {
      final path = 'lights[$i]';
      final item = _object(value, path, {
        'id',
        'position',
        'color',
        'intensity',
      });
      final color = _vector(item['color'], '$path.color');
      final intensity = _number(item['intensity'], '$path.intensity');
      if (intensity < 0 ||
          [color.x, color.y, color.z].any((v) => v < 0 || v > 1)) {
        throw FormatException(
          '$path: intensity must be nonnegative and color in [0, 1]',
        );
      }
      lights.add((
        id: objectId(item, path),
        position: point(item['position'], '$path.position'),
        color: color,
        intensity: intensity,
      ));
    }
    final scene = _relativeAsset(root['scene'], 'scene');
    if (!scene.endsWith('.glb')) {
      throw const FormatException('scene: expected .glb');
    }
    final environment = root['environment'];
    if (environment != null) {
      _relativeAsset(environment, 'environment');
      if (!(environment as String).startsWith('assets/') ||
          !environment.endsWith('.hdr')) {
        throw const FormatException('environment: expected assets/.../*.hdr');
      }
    }
    return LevelManifest._(
      id: id,
      name: _text(root['name'], 'name'),
      sceneAsset: 'assets/maps/$id/$scene',
      environmentAsset: environment as String?,
      min: min,
      max: max,
      floorHeight: floor,
      northYaw:
          _number(root['northYawDegrees'] ?? 0, 'northYawDegrees') *
          degrees2Radians,
      spawns: List.unmodifiable(spawns),
      colliders: List.unmodifiable(colliders),
      buyZones: List.unmodifiable(zones),
      targets: List.unmodifiable(targets),
      pickups: List.unmodifiable(pickups),
      lights: List.unmodifiable(lights),
      metadata: _readLevelMetadata(root, point, objectId, boxSize),
    );
  }
}

Map<String, dynamic> _object(Object? value, String path, Set<String> keys) {
  if (value is! Map<String, dynamic>) {
    throw FormatException('$path: expected object');
  }
  for (final key in value.keys) {
    if (!keys.contains(key)) throw FormatException('$path.$key: unknown field');
  }
  return value;
}

List<dynamic> _list(Object? value, String path) {
  if (value is! List) throw FormatException('$path: expected array');
  return value;
}

String _text(Object? value, String path) {
  if (value is! String || value.trim().isEmpty) {
    throw FormatException('$path: expected nonempty string');
  }
  return value;
}

double _number(Object? value, String path) {
  if (value is! num || !value.isFinite) {
    throw FormatException('$path: expected finite number');
  }
  return value.toDouble();
}

Vector3 _vector(Object? value, String path) {
  final values = _list(value, path);
  if (values.length != 3) {
    throw FormatException('$path: expected three coordinates');
  }
  return Vector3(
    _number(values[0], '$path[0]'),
    _number(values[1], '$path[1]'),
    _number(values[2], '$path[2]'),
  );
}

String _relativeAsset(Object? value, String path) {
  final asset = _text(value, path);
  if (asset.contains(RegExp(r'[:\\?#%]')) ||
      asset
          .split('/')
          .any((part) => part.isEmpty || part == '.' || part == '..')) {
    throw FormatException('$path: expected safe relative asset path');
  }
  return asset;
}
