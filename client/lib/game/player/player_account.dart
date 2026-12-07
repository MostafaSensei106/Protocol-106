import 'dart:math' as math;

import '../weapons/weapon_definition.dart';

enum CombatTeam { attackers, defenders }

enum HitRegion { head, torso, stomach, legs }

typedef DamageResult = ({int healthLost, int armorLost, bool died});

final class PlayerVitals {
  int _health = 100, _armor = 0, _revision = 0;
  bool _helmet = false;
  int get health => _health;
  int get armor => _armor;
  int get revision => _revision;
  bool get helmet => _helmet;
  bool get alive => _health > 0;

  void reset() {
    _health = 100;
    _armor = 0;
    _helmet = false;
    _revision++;
  }

  void respawn() {
    _health = 100;
    _revision++;
  }

  void equipArmor() => _armor = 100;
  void equipHelmet() => _helmet = true;
  void restoreEquipment(int armor, bool helmet) {
    _armor = armor;
    _helmet = helmet;
  }

  DamageResult damage(
    double amount, {
    HitRegion region = HitRegion.torso,
    double armorRatio = .5,
  }) {
    if (!amount.isFinite ||
        amount < 0 ||
        !armorRatio.isFinite ||
        armorRatio < 0 ||
        armorRatio > 1) {
      throw ArgumentError(
        'Damage and armor ratio must be finite and nonnegative',
      );
    }
    if (!alive || amount == 0) {
      return (healthLost: 0, armorLost: 0, died: false);
    }
    final armored =
        _armor > 0 &&
        region != HitRegion.legs &&
        (region != HitRegion.head || _helmet);
    var healthDamage = amount;
    var armorCost = 0.0;
    if (armored) {
      healthDamage = amount * armorRatio;
      armorCost = (amount - healthDamage) * .5;
      if (armorCost > _armor) {
        armorCost = _armor.toDouble();
        healthDamage = amount - armorCost * 2;
      }
    }
    final hp = math.min(_health, healthDamage.floor());
    final ap = math.min(_armor, armorCost.ceil());
    _health -= hp;
    _armor -= ap;
    if (hp > 0 || ap > 0) _revision++;
    return (healthLost: hp, armorLost: ap, died: _health == 0);
  }
}

final class Wallet {
  static const cap = 16000;
  int _balance = 800;
  int get balance => _balance;
  void reset() => _balance = 800;
  void credit(int amount) {
    if (amount < 0) throw ArgumentError.value(amount);
    _balance = math.min(cap, _balance + amount);
  }

  bool spend(int amount) {
    if (amount < 0) throw ArgumentError.value(amount);
    if (_balance < amount) return false;
    _balance -= amount;
    return true;
  }
}

final class UtilityInstance {
  const UtilityInstance(this.id, this.itemId);
  final String id, itemId;
}

final class PlayerAccount {
  PlayerAccount({this.id = 'local', this.team = CombatTeam.attackers});
  final String id;
  CombatTeam team;
  final vitals = PlayerVitals();
  final wallet = Wallet();
  final _weapons = <WeaponSlot, WeaponInstance>{};
  final _utility = <UtilityInstance>[];
  bool defuseKit = false;
  List<WeaponInstance> get weapons => List.unmodifiable(_weapons.values);
  List<UtilityInstance> get utility => List.unmodifiable(_utility);
  WeaponInstance? inSlot(WeaponSlot slot) => _weapons[slot];
  int count(String item) =>
      _utility.where((instance) => instance.itemId == item).length;

  void equip(WeaponInstance weapon) =>
      _weapons[weapon.definition.slot] = weapon;
  WeaponInstance? removeWeapon(String instanceId) {
    for (final slot in WeaponSlot.values) {
      if (_weapons[slot]?.id == instanceId) return _weapons.remove(slot);
    }
    return null;
  }

  void addUtility(UtilityInstance utility) => _utility.add(utility);
  UtilityInstance? consumeUtility(String item) {
    final index = _utility.indexWhere((value) => value.itemId == item);
    return index < 0 ? null : _utility.removeAt(index);
  }

  bool removeUtility(String instanceId) {
    final count = _utility.length;
    _utility.removeWhere((item) => item.id == instanceId);
    return count != _utility.length;
  }

  void clearConsumables() {
    _utility.clear();
    defuseKit = false;
  }

  void reset() {
    vitals.reset();
    wallet.reset();
    _weapons.clear();
    _utility.clear();
    defuseKit = false;
  }
}
