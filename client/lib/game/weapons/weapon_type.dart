import 'weapon_definition.dart';

enum WeaponType { rifle, pistol, carbine, smg, shotgun, sniper, unarmed }

extension WeaponSpecification on WeaponType {
  WeaponDefinition get definition => WeaponDefinition.forType(this);
  String get label => definition.displayName;
  int get magazine => definition.magazineCapacity;
  double get cycle => definition.cycleSeconds;
  double get reloadSeconds => definition.reloadSeconds;
  int get damage => definition.damage;
  String get model => definition.viewModel;
  bool get automatic => definition.fireModes.first == FireMode.automatic;
  double get length => definition.length;
  double get kick => definition.kick;
  double get spread => definition.spread;
  int get pellets => definition.pellets;
  double get adsSensitivity => definition.adsSensitivity;
}
