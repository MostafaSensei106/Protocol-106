import 'dart:math' as math;

import '../../../game/weapons/weapon_type.dart';
import '../../../game/weapons/weapon_definition.dart';
export '../../../game/weapons/weapon_type.dart';

enum WeaponPhase { unequipped, equipping, reloading, cooldown, ready }

class WeaponState {
  WeaponType _type = WeaponType.rifle;
  int _ammo = WeaponDefinition.forType(WeaponType.rifle).magazineCapacity;
  WeaponInstance? _instance;
  WeaponInstance? get instance => _instance;
  WeaponDefinition get definition => _instance?.definition ?? type.definition;
  final _storedModes = <WeaponType, FireMode>{};
  FireMode get fireMode =>
      _instance?.fireMode ?? _storedModes[type] ?? definition.fireModes.first;
  WeaponPhase get phase => type == WeaponType.unarmed
      ? WeaponPhase.unequipped
      : equip > 0
      ? WeaponPhase.equipping
      : reloading
      ? WeaponPhase.reloading
      : cooldown > 0
      ? WeaponPhase.cooldown
      : WeaponPhase.ready;
  bool _requireTriggerRelease = false;
  bool cycleFireMode() {
    if (type == WeaponType.unarmed ||
        reloading ||
        equip > 0 ||
        definition.fireModes.length < 2) {
      return false;
    }
    final modes = definition.fireModes;
    final next = modes[(modes.indexOf(fireMode) + 1) % modes.length];
    if (_instance case final instance?) {
      instance.fireMode = next;
    } else {
      _storedModes[type] = next;
    }
    _requireTriggerRelease = true;
    return true;
  }

  WeaponType get type => _instance?.definition.type ?? _type;
  set type(WeaponType value) {
    _instance = null;
    _type = value;
  }

  int get ammo => _instance?.ammo ?? _ammo;
  set ammo(int value) {
    if (_instance case final instance?) {
      instance.ammo = value;
    } else {
      _ammo = value;
    }
  }

  int get reserve => _instance?.reserve ?? -1;
  bool get finiteAmmo => _instance != null;
  bool _reloadCommitted = false;
  int _shellsAtStart = 0, _shellsInserted = 0;
  final _storedAmmo = <WeaponType, int>{};
  double cooldown = 0, reloadRemaining = 0, recoil = 0, flash = 0, equip = 0;
  bool _triggerHeld = false;
  bool get reloading => reloadRemaining > 0;
  double get reloadProgress =>
      reloading ? 1 - reloadRemaining / definition.reloadSeconds : 0;
  bool step(double dt, {required bool trigger, bool triggerPressed = false}) {
    cooldown = math.max(0, cooldown - dt);
    recoil *= math.exp(-14 * dt);
    flash = math.max(0, flash - dt);
    equip = math.max(0, equip - dt / definition.equipSeconds);
    if (reloading) {
      if (_instance?.definition.supply == AmmoSupply.shells &&
          (trigger || triggerPressed) &&
          ammo > 0) {
        reloadRemaining = 0;
      }
    }
    if (reloading) {
      reloadRemaining = math.max(0, reloadRemaining - dt);
      final instance = _instance;
      if (instance == null) {
        if (!reloading) ammo = definition.magazineCapacity;
      } else if (instance.definition.supply == AmmoSupply.shells) {
        final progress = 1 - reloadRemaining / definition.reloadSeconds;
        final inserted = (progress * _shellsAtStart + 1e-8).floor();
        while (_shellsInserted < inserted && instance.reserve > 0) {
          instance.ammo++;
          instance.reserve--;
          instance.used = true;
          _shellsInserted++;
        }
      } else if (!_reloadCommitted &&
          1 - reloadRemaining / definition.reloadSeconds >=
              definition.reloadCommit) {
        // Rules commit after the magazine enters the receiver. Repeating the
        // animation or cancelling after this point never returns spent ammo.
        _reloadCommitted = true;
        instance.reserve--;
        instance.ammo = definition.magazineCapacity;
        instance.used = true;
      }
    }
    if (_requireTriggerRelease) {
      _triggerHeld = trigger;
      if (trigger) return false;
      _requireTriggerRelease = false;
    }
    final fresh = triggerPressed || (trigger && !_triggerHeld);
    _triggerHeld = trigger;
    if (type == WeaponType.unarmed ||
        (!trigger && !triggerPressed) ||
        reloading ||
        equip > 0 ||
        cooldown > 0 ||
        (fireMode == FireMode.semiAutomatic && !fresh)) {
      return false;
    }
    if (ammo == 0) {
      reload();
      return false;
    }
    ammo--;
    if (_instance != null) _instance!.used = true;
    cooldown = definition.cycleSeconds;
    recoil = math.min(1.5, recoil + definition.kick);
    flash = 0.055;
    return true;
  }

  void reload() {
    if (type != WeaponType.unarmed &&
        !reloading &&
        ammo < definition.magazineCapacity &&
        reserve != 0) {
      reloadRemaining = definition.reloadSeconds;
      _reloadCommitted = false;
      _shellsAtStart = math.min(
        definition.magazineCapacity - ammo,
        math.max(0, reserve),
      );
      _shellsInserted = 0;
    }
  }

  void switchTo(WeaponType next, {int? rounds}) {
    if (_instance != null) {
      throw StateError('Owned weapons must be equipped with bind');
    }
    if (next == type && rounds == null) return;
    if (type != WeaponType.unarmed) _storedAmmo[type] = ammo;
    type = next;
    ammo = rounds ?? _storedAmmo[next] ?? next.magazine;
    reloadRemaining = 0;
    cooldown = 0.15;
    equip = 1;
    _triggerHeld = false;
    _requireTriggerRelease = false;
  }

  void bind(WeaponInstance? instance) {
    if (identical(instance, _instance) && instance != null) return;
    _instance = instance;
    if (instance == null) {
      _type = WeaponType.unarmed;
      _ammo = 0;
    }
    reloadRemaining = 0;
    cooldown = .15;
    equip = 1;
    flash = recoil = 0;
    _triggerHeld = false;
    _reloadCommitted = false;
    _requireTriggerRelease = false;
  }

  void reset() {
    _instance = null;
    type = WeaponType.rifle;
    ammo = definition.magazineCapacity;
    _storedAmmo.clear();
    _storedModes.clear();
    cooldown = 0;
    reloadRemaining = 0;
    recoil = 0;
    flash = 0;
    equip = 0;
    _triggerHeld = false;
    _requireTriggerRelease = false;
  }
}
