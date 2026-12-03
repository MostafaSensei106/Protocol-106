import 'dart:math' as math;

enum WeaponType { rifle, pistol, carbine, smg, shotgun, sniper, unarmed }

extension WeaponSpecification on WeaponType {
  String get label => switch (this) {
    WeaponType.rifle => 'M4A1',
    WeaponType.pistol => 'M1911',
    WeaponType.carbine => 'SCAR-L',
    WeaponType.smg => 'MP5A5',
    WeaponType.shotgun => 'M870',
    WeaponType.sniper => 'M24',
    WeaponType.unarmed => 'UNARMED',
  };
  int get magazine => switch (this) {
    WeaponType.rifle || WeaponType.carbine => 30,
    WeaponType.pistol => 8,
    WeaponType.smg => 50,
    WeaponType.shotgun => 8,
    WeaponType.sniper => 10,
    WeaponType.unarmed => 0,
  };
  double get cycle => switch (this) {
    WeaponType.rifle => 0.11,
    WeaponType.carbine => 0.09,
    WeaponType.smg => 0.065,
    WeaponType.pistol => 0.22,
    WeaponType.shotgun => 0.8,
    WeaponType.sniper => 1.1,
    WeaponType.unarmed => 1,
  };
  double get reloadSeconds => switch (this) {
    WeaponType.pistol => 1.55,
    WeaponType.smg => 2.0,
    WeaponType.shotgun => 2.8,
    WeaponType.sniper => 2.6,
    _ => 2.2,
  };
  int get damage => switch (this) {
    WeaponType.rifle => 34,
    WeaponType.carbine => 30,
    WeaponType.pistol => 50,
    WeaponType.smg => 22,
    WeaponType.shotgun => 20,
    WeaponType.sniper => 100,
    WeaponType.unarmed => 0,
  };
  String get model => switch (this) {
    WeaponType.rifle => 'fp_m4a1',
    WeaponType.pistol => 'fp_m1911',
    WeaponType.carbine => 'fp_scarl',
    WeaponType.smg => 'fp_mp5a5',
    WeaponType.shotgun => 'fp_shotgun',
    WeaponType.sniper => 'fp_m24',
    WeaponType.unarmed => '',
  };
  bool get automatic =>
      this == WeaponType.rifle ||
      this == WeaponType.carbine ||
      this == WeaponType.smg;
  double get length => switch (this) {
    WeaponType.pistol => 0.36,
    WeaponType.smg => 0.65,
    WeaponType.sniper => 1.0,
    _ => 0.85,
  };
  double get kick => switch (this) {
    WeaponType.shotgun || WeaponType.sniper => 1.1,
    WeaponType.smg => 0.35,
    WeaponType.pistol => 0.48,
    _ => 0.6,
  };
  double get spread => this == WeaponType.shotgun ? 0.035 : 0;
  int get pellets => this == WeaponType.shotgun ? 6 : 1;

  /// Aim-down-sights multiplier applied to look sensitivity. A scoped rifle
  /// needs finer control; a pistol keeps most of its hip-fire speed.
  double get adsSensitivity => switch (this) {
    WeaponType.sniper => 0.38,
    WeaponType.pistol => 0.82,
    _ => 0.68,
  };
}

class WeaponState {
  WeaponType type = WeaponType.rifle;
  int ammo = 30;
  final _storedAmmo = <WeaponType, int>{};
  double cooldown = 0, reloadRemaining = 0, recoil = 0, flash = 0, equip = 0;
  bool _triggerHeld = false;
  bool get reloading => reloadRemaining > 0;
  double get reloadProgress =>
      reloading ? 1 - reloadRemaining / type.reloadSeconds : 0;
  bool step(double dt, {required bool trigger}) {
    cooldown = math.max(0, cooldown - dt);
    recoil *= math.exp(-14 * dt);
    flash = math.max(0, flash - dt);
    equip = math.max(0, equip - dt * 4);
    if (reloading) {
      reloadRemaining = math.max(0, reloadRemaining - dt);
      if (!reloading) ammo = type.magazine;
    }
    final fresh = trigger && !_triggerHeld;
    _triggerHeld = trigger;
    if (type == WeaponType.unarmed ||
        !trigger ||
        reloading ||
        equip > 0 ||
        cooldown > 0 ||
        (!type.automatic && !fresh)) {
      return false;
    }
    if (ammo == 0) {
      reload();
      return false;
    }
    ammo--;
    cooldown = type.cycle;
    recoil = math.min(1.5, recoil + type.kick);
    flash = 0.055;
    return true;
  }

  void reload() {
    if (type != WeaponType.unarmed && !reloading && ammo < type.magazine) {
      reloadRemaining = type.reloadSeconds;
    }
  }

  void switchTo(WeaponType next, {int? rounds}) {
    if (next == type && rounds == null) return;
    if (type != WeaponType.unarmed) _storedAmmo[type] = ammo;
    type = next;
    ammo = rounds ?? _storedAmmo[next] ?? next.magazine;
    reloadRemaining = 0;
    cooldown = 0.15;
    equip = 1;
    _triggerHeld = false;
  }

  void reset() {
    type = WeaponType.rifle;
    ammo = 30;
    _storedAmmo.clear();
    cooldown = 0;
    reloadRemaining = 0;
    recoil = 0;
    flash = 0;
    equip = 0;
    _triggerHeld = false;
  }
}
