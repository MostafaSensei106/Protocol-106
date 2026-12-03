import 'dart:math' as math;

import 'package:vector_math/vector_math.dart';

import 'weapon_state.dart';

class DampedSpring {
  double value = 0, velocity = 0;
  void step(double dt, double frequency) {
    final c = velocity + frequency * value;
    final decay = math.exp(-frequency * dt);
    value = (value + c * dt) * decay;
    velocity = (velocity - frequency * c * dt) * decay;
  }

  void reset() {
    value = velocity = 0;
  }
}

/// Visual recoil shares the aim direction with hitscan; mouse input stays raw.
class WeaponFeedback {
  final pitch = DampedSpring(), yaw = DampedSpring(), roll = DampedSpring();
  final kick = DampedSpring();
  void fire(WeaponType type, int shot, bool aiming) {
    final strength = type.kick * (aiming ? .65 : 1);
    pitch.velocity += strength * .72;
    yaw.velocity += math.sin(shot * 2.4) * strength * .15;
    roll.velocity += (shot.isEven ? 1 : -1) * strength * .10;
    kick.velocity += strength * 1.7;
  }

  void step(double dt) {
    pitch.step(dt, 17);
    yaw.step(dt, 19);
    roll.step(dt, 21);
    kick.step(dt, 23);
  }

  Vector3 direction(double playerYaw, double playerPitch) {
    final y = playerYaw + yaw.value,
        p = (playerPitch + pitch.value).clamp(-1.53, 1.53);
    return Vector3(
      math.sin(y) * math.cos(p),
      math.sin(p),
      math.cos(y) * math.cos(p),
    );
  }

  void reset() {
    pitch.reset();
    yaw.reset();
    roll.reset();
    kick.reset();
  }
}
