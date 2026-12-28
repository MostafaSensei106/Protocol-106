import 'package:vector_math/vector_math.dart';

import 'weapon_state.dart';
import '../../../core/physics/dropped_weapon_body.dart';
import '../../../game/weapons/weapon_definition.dart';

class WeaponPickup {
  WeaponPickup({
    required this.id,
    required this.type,
    required this.position,
    required this.ammo,
    this.onRack = false,
    this.instance,
    this.body,
    Quaternion? rotation,
  }) : rotation = rotation ?? body?.rotation ?? Quaternion.identity();
  final int id;
  final WeaponType type;
  final Vector3 position;
  final int ammo;
  final bool onRack;
  final WeaponInstance? instance;
  final DroppedWeaponBody? body;
  final Quaternion rotation;
}
