part of 'level_manifest.dart';

typedef LevelAudioZone = ({
  String id,
  Vector3 center,
  Vector3 size,
  String asset,
  double volume,
  int priority,
});
typedef LevelTrigger = ({
  String id,
  Vector3 center,
  Vector3 size,
  String event,
  String message,
  bool once,
});
typedef LevelNavPoint = ({String id, Vector3 position});
typedef LevelNavLink = ({String from, String to});
typedef LevelLodVariant = ({String node, double screenSize});
typedef LevelLodGroup = ({
  String id,
  List<LevelLodVariant> levels,
  double hysteresis,
});

class LevelMetadata {
  const LevelMetadata({
    required this.audioZones,
    required this.triggers,
    required this.navPoints,
    required this.navLinks,
    required this.lodGroups,
  });
  final List<LevelAudioZone> audioZones;
  final List<LevelTrigger> triggers;
  final List<LevelNavPoint> navPoints;
  final List<LevelNavLink> navLinks;
  final List<LevelLodGroup> lodGroups;
}

LevelMetadata _readLevelMetadata(
  Map<String, dynamic> root,
  Vector3 Function(Object?, String) point,
  String Function(Map<String, dynamic>, String) objectId,
  Vector3 Function(Map<String, dynamic>, String, Vector3) boxSize,
) {
  final audio = <LevelAudioZone>[];
  for (final (i, value) in _list(
    root['audioZones'] ?? [],
    'audioZones',
  ).indexed) {
    final path = 'audioZones[$i]';
    final item = _object(value, path, {
      'id',
      'center',
      'size',
      'asset',
      'volume',
      'priority',
    });
    final center = point(item['center'], '$path.center');
    final asset = _relativeAsset(item['asset'], '$path.asset');
    if (!asset.startsWith('assets/') ||
        !RegExp(r'\.(wav|ogg)$').hasMatch(asset)) {
      throw FormatException(
        '$path.asset: expected bundled assets/... wav or ogg',
      );
    }
    final volume = _number(item['volume'] ?? 1, '$path.volume');
    final priority = item['priority'] ?? 0;
    if (volume < 0 || volume > 1 || priority is! int) {
      throw FormatException(
        '$path: volume must be in [0,1] and priority an integer',
      );
    }
    audio.add((
      id: objectId(item, path),
      center: center,
      size: boxSize(item, path, center),
      asset: asset,
      volume: volume,
      priority: priority,
    ));
  }
  final triggers = <LevelTrigger>[];
  for (final (i, value) in _list(root['triggers'] ?? [], 'triggers').indexed) {
    final path = 'triggers[$i]';
    final item = _object(value, path, {
      'id',
      'center',
      'size',
      'event',
      'message',
      'once',
    });
    final center = point(item['center'], '$path.center');
    final event = _text(item['event'], '$path.event');
    if (!RegExp(r'^[a-z][a-z0-9_.-]*$').hasMatch(event)) {
      throw FormatException(
        '$path.event: expected a lowercase event identifier',
      );
    }
    if (item['once'] != null && item['once'] is! bool) {
      throw FormatException('$path.once: expected boolean');
    }
    final message = item['message'] ?? '';
    if (message is! String) {
      throw FormatException('$path.message: expected string');
    }
    triggers.add((
      id: objectId(item, path),
      center: center,
      size: boxSize(item, path, center),
      event: event,
      message: message,
      once: item['once'] == true,
    ));
  }
  final points = <LevelNavPoint>[];
  final links = <LevelNavLink>[];
  final navIds = <String>{};
  final nav = _object(root['navigation'] ?? <String, dynamic>{}, 'navigation', {
    'points',
    'links',
  });
  for (final (i, value) in _list(
    nav['points'] ?? [],
    'navigation.points',
  ).indexed) {
    final path = 'navigation.points[$i]';
    final item = _object(value, path, {'id', 'position'});
    final id = objectId(item, path);
    navIds.add(id);
    points.add((id: id, position: point(item['position'], '$path.position')));
  }
  final edges = <String>{};
  for (final (i, value) in _list(
    nav['links'] ?? [],
    'navigation.links',
  ).indexed) {
    final path = 'navigation.links[$i]';
    final item = _object(value, path, {'from', 'to'});
    final from = _text(item['from'], '$path.from'),
        to = _text(item['to'], '$path.to');
    if (from == to || !navIds.contains(from) || !navIds.contains(to)) {
      throw FormatException(
        '$path: links require two distinct existing navigation points',
      );
    }
    final pair = [from, to]..sort();
    final key = '${pair[0].length}:${pair[0]}${pair[1]}';
    if (!edges.add(key)) {
      throw FormatException('$path: duplicate undirected link');
    }
    links.add((from: from, to: to));
  }
  final groups = <LevelLodGroup>[];
  final usedNodes = <String>{};
  for (final (i, value) in _list(
    root['lodGroups'] ?? [],
    'lodGroups',
  ).indexed) {
    final path = 'lodGroups[$i]';
    final item = _object(value, path, {'id', 'levels', 'hysteresis'});
    final hysteresis = _number(item['hysteresis'] ?? .1, '$path.hysteresis');
    if (hysteresis < 0 || hysteresis > .5) {
      throw FormatException('$path.hysteresis: expected [0,.5]');
    }
    final levels = <LevelLodVariant>[];
    var previous = double.infinity;
    for (final (j, value) in _list(item['levels'], '$path.levels').indexed) {
      final variant = _object(value, '$path.levels[$j]', {
        'node',
        'screenSize',
      });
      final node = _text(variant['node'], '$path.levels[$j].node');
      final size = _number(
        variant['screenSize'],
        '$path.levels[$j].screenSize',
      );
      if (size < 0 || size > 1 || size >= previous || !usedNodes.add(node)) {
        throw FormatException(
          '$path.levels[$j]: unique nodes and descending screenSize in [0,1] required',
        );
      }
      previous = size;
      levels.add((node: node, screenSize: size));
    }
    if (levels.length < 2) {
      throw FormatException('$path.levels: at least two variants required');
    }
    groups.add((
      id: objectId(item, path),
      levels: List.unmodifiable(levels),
      hysteresis: hysteresis,
    ));
  }
  return LevelMetadata(
    audioZones: List.unmodifiable(audio),
    triggers: List.unmodifiable(triggers),
    navPoints: List.unmodifiable(points),
    navLinks: List.unmodifiable(links),
    lodGroups: List.unmodifiable(groups),
  );
}
