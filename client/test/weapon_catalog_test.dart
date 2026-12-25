import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:protocol106_client/game/weapons/weapon_definition.dart';
import 'package:protocol106_client/features/training/game/weapon_state.dart';

void main() {
  test('versioned weapon content has unique types and existing models', () {
    final document =
        jsonDecode(File('assets/data/weapons.json').readAsStringSync()) as Map;
    final definitions = [
      for (final entry in document['weapons'] as List)
        WeaponDefinition.fromJson(entry),
    ];
    expect(definitions.map((weapon) => weapon.type).toSet().length, 6);
    expect(definitions.map((weapon) => weapon.id).toSet().length, 6);
    for (final weapon in definitions) {
      expect(File(weapon.viewModelAsset).existsSync(), isTrue);
    }
    final invalid = Map<String, dynamic>.from(
      (document['weapons'] as List).first as Map,
    )..['cycleSeconds'] = 0;
    expect(() => WeaponDefinition.fromJson(invalid), throwsFormatException);
    final tuned = Map<String, dynamic>.from(
      (document['weapons'] as List).first as Map,
    )..['magazineCapacity'] = 42;
    final instance = WeaponInstance('tuned', WeaponDefinition.fromJson(tuned));
    expect(instance.ammo, 42);
  });

  test(
    'mode changes block a held trigger and survive owned weapon switching',
    () {
      final rifle = WeaponInstance(
        'rifle',
        WeaponDefinition.forType(WeaponType.rifle),
      );
      final pistol = WeaponInstance(
        'pistol',
        WeaponDefinition.forType(WeaponType.pistol),
      );
      final weapon = WeaponState()..bind(rifle);
      weapon.step(.3, trigger: false);
      expect(weapon.cycleFireMode(), isTrue);
      expect(weapon.fireMode, FireMode.semiAutomatic);
      expect(weapon.step(.1, trigger: true), isFalse);
      weapon.step(.01, trigger: false);
      expect(weapon.step(.01, trigger: true), isTrue);
      expect(weapon.step(.2, trigger: true), isFalse);
      weapon.bind(pistol);
      weapon.step(.3, trigger: false);
      expect(weapon.cycleFireMode(), isFalse);
      weapon.bind(rifle);
      expect(weapon.fireMode, FireMode.semiAutomatic);
      expect(rifle.ammo, rifle.definition.magazineCapacity - 1);
    },
  );
}
