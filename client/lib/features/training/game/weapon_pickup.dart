import 'package:vector_math/vector_math.dart';

import 'weapon_state.dart';

class WeaponPickup {
  WeaponPickup({
    required this.id,
    required this.type,
    required this.position,
    required this.ammo,
    this.onRack = false,
  });
  final int id;
  final WeaponType type;
  final Vector3 position;
  final int ammo;
  final bool onRack;
}
