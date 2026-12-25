import 'weapon_type.dart';

enum WeaponSlot { primary, secondary }

enum AmmoSupply { magazines, shells }

enum FireMode { automatic, semiAutomatic }

/// Immutable content, independent from ammunition, timers and animation state.
final class WeaponDefinition {
  const WeaponDefinition(
    this.id,
    this.type,
    this.price,
    this.slot, {
    this.supply = AmmoSupply.magazines,
    this.startReserve = 3,
    this.displayName = 'Training weapon',
    this.viewModel = '',
    this.magazineCapacity = 30,
    this.cycleSeconds = .11,
    this.reloadSeconds = 2.2,
    this.damage = 34,
    this.length = .85,
    this.kick = .6,
    this.spread = 0,
    this.pellets = 1,
    this.adsSensitivity = .68,
    this.equipSeconds = .25,
    this.reloadCommit = .65,
    this.fireModes = const [FireMode.automatic],
  });
  final String id, displayName, viewModel;
  final WeaponType type;
  final int price, startReserve, magazineCapacity, damage, pellets;
  final WeaponSlot slot;
  final AmmoSupply supply;
  final double cycleSeconds,
      reloadSeconds,
      length,
      kick,
      spread,
      adsSensitivity,
      equipSeconds,
      reloadCommit;
  final List<FireMode> fireModes;
  String get viewModelAsset =>
      viewModel.isEmpty ? '' : 'assets/resources/models/$viewModel.glb';

  static const _unarmed = WeaponDefinition(
    'unarmed',
    WeaponType.unarmed,
    0,
    WeaponSlot.secondary,
    displayName: 'UNARMED',
    magazineCapacity: 0,
    damage: 0,
    cycleSeconds: 1,
    fireModes: [FireMode.semiAutomatic],
  );
  static const defaults = [
    WeaponDefinition(
      'm4a1',
      WeaponType.rifle,
      2900,
      WeaponSlot.primary,
      supply: AmmoSupply.magazines,
      startReserve: 3,
      displayName: 'M4A1',
      viewModel: 'fp_m4a1',
      magazineCapacity: 30,
      cycleSeconds: 0.11,
      reloadSeconds: 2.2,
      damage: 34,
      length: 0.85,
      kick: 0.6,
      spread: 0,
      pellets: 1,
      adsSensitivity: 0.68,
      equipSeconds: 0.25,
      reloadCommit: 0.65,
      fireModes: [FireMode.automatic, FireMode.semiAutomatic],
    ),
    WeaponDefinition(
      'm1911',
      WeaponType.pistol,
      300,
      WeaponSlot.secondary,
      supply: AmmoSupply.magazines,
      startReserve: 3,
      displayName: 'M1911',
      viewModel: 'fp_m1911',
      magazineCapacity: 8,
      cycleSeconds: 0.22,
      reloadSeconds: 1.55,
      damage: 50,
      length: 0.36,
      kick: 0.48,
      spread: 0,
      pellets: 1,
      adsSensitivity: 0.82,
      equipSeconds: 0.25,
      reloadCommit: 0.65,
      fireModes: [FireMode.semiAutomatic],
    ),
    WeaponDefinition(
      'scarl',
      WeaponType.carbine,
      3000,
      WeaponSlot.primary,
      supply: AmmoSupply.magazines,
      startReserve: 3,
      displayName: 'SCAR-L',
      viewModel: 'fp_scarl',
      magazineCapacity: 30,
      cycleSeconds: 0.09,
      reloadSeconds: 2.2,
      damage: 30,
      length: 0.85,
      kick: 0.6,
      spread: 0,
      pellets: 1,
      adsSensitivity: 0.68,
      equipSeconds: 0.25,
      reloadCommit: 0.65,
      fireModes: [FireMode.automatic, FireMode.semiAutomatic],
    ),
    WeaponDefinition(
      'mp5a5',
      WeaponType.smg,
      1500,
      WeaponSlot.primary,
      supply: AmmoSupply.magazines,
      startReserve: 3,
      displayName: 'MP5A5',
      viewModel: 'fp_mp5a5',
      magazineCapacity: 50,
      cycleSeconds: 0.065,
      reloadSeconds: 2.0,
      damage: 22,
      length: 0.65,
      kick: 0.35,
      spread: 0,
      pellets: 1,
      adsSensitivity: 0.68,
      equipSeconds: 0.25,
      reloadCommit: 0.65,
      fireModes: [FireMode.automatic, FireMode.semiAutomatic],
    ),
    WeaponDefinition(
      'm870',
      WeaponType.shotgun,
      1050,
      WeaponSlot.primary,
      supply: AmmoSupply.shells,
      startReserve: 24,
      displayName: 'M870',
      viewModel: 'fp_shotgun',
      magazineCapacity: 8,
      cycleSeconds: 0.8,
      reloadSeconds: 2.8,
      damage: 20,
      length: 0.85,
      kick: 1.1,
      spread: 0.035,
      pellets: 6,
      adsSensitivity: 0.68,
      equipSeconds: 0.25,
      reloadCommit: 0.65,
      fireModes: [FireMode.semiAutomatic],
    ),
    WeaponDefinition(
      'm24',
      WeaponType.sniper,
      4750,
      WeaponSlot.primary,
      supply: AmmoSupply.magazines,
      startReserve: 2,
      displayName: 'M24',
      viewModel: 'fp_m24',
      magazineCapacity: 10,
      cycleSeconds: 1.1,
      reloadSeconds: 2.6,
      damage: 100,
      length: 1.0,
      kick: 1.1,
      spread: 0,
      pellets: 1,
      adsSensitivity: 0.38,
      equipSeconds: 0.25,
      reloadCommit: 0.65,
      fireModes: [FireMode.semiAutomatic],
    ),
  ];
  static Map<WeaponType, WeaponDefinition> _definitions = {
    for (final definition in defaults) definition.type: definition,
  };
  static List<WeaponDefinition> get catalog =>
      List.unmodifiable(_definitions.values);
  static WeaponDefinition forType(WeaponType type) =>
      type == WeaponType.unarmed ? _unarmed : _definitions[type]!;

  /// Install atomically at startup, before creating sessions or purchases.
  static void installCatalog(Object? document) {
    if (document is! Map ||
        document['schemaVersion'] != 1 ||
        document['weapons'] is! List) {
      throw const FormatException(
        'weapons.json: expected schemaVersion 1 and weapons list',
      );
    }
    final definitions = <WeaponType, WeaponDefinition>{};
    final ids = <String>{};
    for (final item in document['weapons'] as List) {
      final definition = WeaponDefinition.fromJson(item);
      if (!ids.add(definition.id) || definitions.containsKey(definition.type)) {
        throw const FormatException(
          'weapons.json: duplicate weapon id or type',
        );
      }
      definitions[definition.type] = definition;
    }
    if (definitions.length != WeaponType.values.length - 1) {
      throw const FormatException(
        'weapons.json: every playable weapon type is required',
      );
    }
    _definitions = Map.unmodifiable(definitions);
  }

  factory WeaponDefinition.fromJson(Object? value) {
    if (value is! Map) throw const FormatException('Weapon must be an object');
    String text(String key) {
      final item = value[key];
      if (item is! String || item.trim().isEmpty) {
        throw FormatException('Weapon.$key: expected text');
      }
      return item;
    }

    double number(String key, double min, double max) {
      final item = value[key];
      if (item is! num || !item.isFinite || item < min || item > max) {
        throw FormatException('Weapon.$key: expected number in [$min, $max]');
      }
      return item.toDouble();
    }

    int integer(String key, int min, int max) {
      final item = number(key, min.toDouble(), max.toDouble());
      if (item != item.roundToDouble()) {
        throw FormatException('Weapon.$key: expected integer');
      }
      return item.toInt();
    }

    T named<T extends Enum>(String key, List<T> values) => values.firstWhere(
      (item) => item.name == text(key),
      orElse: () => throw FormatException('Weapon.$key: unknown value'),
    );
    final type = named('type', WeaponType.values);
    final id = text('id'), model = text('viewModel');
    if (type == WeaponType.unarmed ||
        !RegExp(r'^[a-z][a-z0-9_]*$').hasMatch(id) ||
        !RegExp(r'^fp_[a-z0-9_]+$').hasMatch(model)) {
      throw const FormatException(
        'Weapon id, type or model reference is invalid',
      );
    }
    final rawModes = value['fireModes'];
    if (rawModes is! List || rawModes.isEmpty) {
      throw const FormatException('Weapon.fireModes: expected nonempty list');
    }
    final modes = [
      for (final raw in rawModes)
        FireMode.values.firstWhere(
          (mode) => mode.name == raw,
          orElse: () => throw const FormatException('Unknown fire mode'),
        ),
    ];
    if (modes.toSet().length != modes.length) {
      throw const FormatException('Duplicate fire mode');
    }
    return WeaponDefinition(
      id,
      type,
      integer('price', 0, 16000),
      named('slot', WeaponSlot.values),
      supply: named('supply', AmmoSupply.values),
      startReserve: integer('startReserve', 0, 999),
      displayName: text('displayName'),
      viewModel: model,
      magazineCapacity: integer('magazineCapacity', 1, 200),
      cycleSeconds: number('cycleSeconds', .01, 5),
      reloadSeconds: number('reloadSeconds', .1, 15),
      damage: integer('damage', 1, 1000),
      length: number('length', .05, 3),
      kick: number('kick', 0, 5),
      spread: number('spread', 0, .5),
      pellets: integer('pellets', 1, 32),
      adsSensitivity: number('adsSensitivity', .1, 1.5),
      equipSeconds: number('equipSeconds', .01, 5),
      reloadCommit: number('reloadCommit', .1, 1),
      fireModes: List.unmodifiable(modes),
    );
  }
}

/// This object moves between loadouts and world pickups; it is never refilled
/// merely because a weapon of the same type was equipped again.
final class WeaponInstance {
  WeaponInstance(this.id, this.definition, {int? ammo, int? reserve})
    : ammo = ammo ?? definition.magazineCapacity,
      reserve = reserve ?? definition.startReserve,
      fireMode = definition.fireModes.first;
  final String id;
  final WeaponDefinition definition;
  int ammo, reserve;
  FireMode fireMode;
  bool used = false, dropped = false;
}
