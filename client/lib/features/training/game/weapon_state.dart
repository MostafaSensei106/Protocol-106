import 'dart:math' as math;

enum WeaponType { rifle, pistol }

extension WeaponSpecification on WeaponType {
  String get label => this == WeaponType.rifle ? 'AK-47' : 'M1911';
  int get magazine => this == WeaponType.rifle ? 30 : 8;
  double get cycle => this == WeaponType.rifle ? 0.11 : 0.22;
  double get reloadSeconds => this == WeaponType.rifle ? 2.2 : 1.55;
  int get damage => this == WeaponType.rifle ? 34 : 50;
  String get model => this == WeaponType.rifle ? 'ak47' : 'm1911';
}

class WeaponState {
  WeaponType type = WeaponType.rifle;
  int ammo = 30;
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
    final freshPress = trigger && !_triggerHeld;
    _triggerHeld = trigger;
    if (!trigger ||
        reloading ||
        equip > 0 ||
        cooldown > 0 ||
        (type == WeaponType.pistol && !freshPress)) {
      return false;
    }
    if (ammo == 0) {
      reload();
      return false;
    }
    ammo--;
    cooldown = type.cycle;
    recoil = math.min(1.5, recoil + 0.6);
    flash = 0.045;
    return true;
  }

  void reload() {
    if (!reloading && ammo < type.magazine) {
      reloadRemaining = type.reloadSeconds;
    }
  }

  void switchTo(WeaponType next) {
    if (next == type) return;
    type = next;
    ammo = next.magazine;
    reloadRemaining = 0;
    cooldown = 0.15;
    equip = 1;
    _triggerHeld = false;
  }

  void reset() {
    type = WeaponType.rifle;
    ammo = 30;
    cooldown = 0;
    reloadRemaining = 0;
    recoil = 0;
    flash = 0;
    equip = 0;
    _triggerHeld = false;
  }
}
