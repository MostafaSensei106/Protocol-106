import 'weapon_type.dart';

enum WeaponSlot { primary, secondary }

enum AmmoSupply { magazines, shells }

final class WeaponDefinition {
  const WeaponDefinition(
    this.id,
    this.type,
    this.price,
    this.slot, {
    this.supply = AmmoSupply.magazines,
    this.startReserve = 3,
  });
  final String id;
  final WeaponType type;
  final int price, startReserve;
  final WeaponSlot slot;
  final AmmoSupply supply;

  static const catalog = [
    WeaponDefinition('m4a1', WeaponType.rifle, 2900, WeaponSlot.primary),
    WeaponDefinition('m1911', WeaponType.pistol, 300, WeaponSlot.secondary),
    WeaponDefinition('scarl', WeaponType.carbine, 3000, WeaponSlot.primary),
    WeaponDefinition('mp5a5', WeaponType.smg, 1500, WeaponSlot.primary),
    WeaponDefinition(
      'm870',
      WeaponType.shotgun,
      1050,
      WeaponSlot.primary,
      supply: AmmoSupply.shells,
      startReserve: 24,
    ),
    WeaponDefinition(
      'm24',
      WeaponType.sniper,
      4750,
      WeaponSlot.primary,
      startReserve: 2,
    ),
  ];
  static WeaponDefinition forType(WeaponType type) =>
      catalog.firstWhere((definition) => definition.type == type);
}

/// This object moves between loadouts and world pickups; it is never refilled
/// merely because a weapon of the same type was equipped again.
final class WeaponInstance {
  WeaponInstance(this.id, this.definition, {int? ammo, int? reserve})
    : ammo = ammo ?? definition.type.magazine,
      reserve = reserve ?? definition.startReserve;
  final String id;
  final WeaponDefinition definition;
  int ammo, reserve;
  bool used = false, dropped = false;
}
