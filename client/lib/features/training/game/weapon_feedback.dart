import 'dart:math' as math;

import 'package:vector_math/vector_math.dart';

import 'weapon_state.dart';

class DampedSpring {
  double value = 0, prevValue = 0, velocity = 0;

  void step(double dt, double frequency) {
    prevValue = value;
    final c = velocity + frequency * value;
    final decay = math.exp(-frequency * dt);
    value = (value + c * dt) * decay;
    velocity = (velocity - frequency * c * dt) * decay;
  }

  double at(double alpha) => prevValue + (value - prevValue) * alpha;

  void reset() {
    value = prevValue = velocity = 0;
  }
}

class _RecoilProfile {
  const _RecoilProfile({
    required this.camPitch,
    required this.camYaw,
    required this.camRoll,
    required this.fovKick,
    required this.kickZ,
    required this.gunPitch,
    required this.gunYaw,
    required this.gunRoll,
    required this.gunRise,
    required this.gunJoltX,
  });

  final double camPitch,
      camYaw,
      camRoll,
      fovKick,
      kickZ,
      gunPitch,
      gunYaw,
      gunRoll,
      gunRise,
      gunJoltX;
}

/// Visual recoil shares aim direction with hitscan while separating camera
/// punch from weapon rattle/kick; mouse input stays raw.
class WeaponFeedback {
  // Camera springs
  final pitch = DampedSpring(),
      yaw = DampedSpring(),
      roll = DampedSpring(),
      fovKick = DampedSpring();

  // Weapon viewmodel kick & shake springs
  final kick = DampedSpring(),
      weaponPitch = DampedSpring(),
      weaponYaw = DampedSpring(),
      weaponRoll = DampedSpring(),
      weaponRise = DampedSpring(),
      weaponJoltX = DampedSpring();

  double _sprayHeat = 0;

  static _RecoilProfile _profile(WeaponType type) => switch (type) {
    WeaponType.pistol => const _RecoilProfile(
      camPitch: 0.42,
      camYaw: 0.12,
      camRoll: 0.16,
      fovKick: 0.45,
      kickZ: 0.95,
      gunPitch: 1.05,
      gunYaw: 0.18,
      gunRoll: 0.42,
      gunRise: 0.22,
      gunJoltX: 0.10,
    ),
    WeaponType.smg => const _RecoilProfile(
      camPitch: 0.24,
      camYaw: 0.14,
      camRoll: 0.12,
      fovKick: 0.25,
      kickZ: 0.65,
      gunPitch: 0.42,
      gunYaw: 0.34,
      gunRoll: 0.32,
      gunRise: 0.11,
      gunJoltX: 0.18,
    ),
    WeaponType.carbine => const _RecoilProfile(
      camPitch: 0.50,
      camYaw: 0.18,
      camRoll: 0.18,
      fovKick: 0.55,
      kickZ: 1.18,
      gunPitch: 0.72,
      gunYaw: 0.28,
      gunRoll: 0.40,
      gunRise: 0.18,
      gunJoltX: 0.14,
    ),
    WeaponType.shotgun => const _RecoilProfile(
      camPitch: 0.92,
      camYaw: 0.22,
      camRoll: 0.36,
      fovKick: 1.25,
      kickZ: 2.10,
      gunPitch: 1.38,
      gunYaw: 0.32,
      gunRoll: 0.70,
      gunRise: 0.34,
      gunJoltX: 0.18,
    ),
    WeaponType.sniper => const _RecoilProfile(
      camPitch: 1.02,
      camYaw: 0.20,
      camRoll: 0.32,
      fovKick: 1.40,
      kickZ: 1.95,
      gunPitch: 1.25,
      gunYaw: 0.25,
      gunRoll: 0.60,
      gunRise: 0.30,
      gunJoltX: 0.14,
    ),
    _ => const _RecoilProfile(
      camPitch: 0.44,
      camYaw: 0.15,
      camRoll: 0.15,
      fovKick: 0.48,
      kickZ: 1.02,
      gunPitch: 0.64,
      gunYaw: 0.24,
      gunRoll: 0.34,
      gunRise: 0.15,
      gunJoltX: 0.12,
    ),
  };

  void fire(WeaponType type, int shot, bool aiming) {
    final p = _profile(type);
    final aimCamScale = aiming ? 0.65 : 1.0;
    final aimGunScale = aiming ? 0.52 : 1.0;
    final heatBoost = 1.0 + (_sprayHeat * 0.28).clamp(0.0, 0.55);

    final swaySign = math.sin(shot * 2.37);
    final altSign = shot.isEven ? 1.0 : -1.0;
    final rattle = math.cos(shot * 3.71);

    // Camera recoil & horizon shake
    pitch.velocity += p.camPitch * aimCamScale * heatBoost;
    yaw.velocity += swaySign * p.camYaw * aimCamScale * heatBoost;
    roll.velocity +=
        (altSign * 0.75 + swaySign * 0.25) * p.camRoll * aimCamScale;
    fovKick.velocity += p.fovKick * (aiming ? 0.8 : 1.0);

    // Weapon viewmodel kick & shake (gun visibly kicks, twists, and rattles)
    kick.velocity += p.kickZ * (aiming ? 0.72 : 1.0);
    weaponPitch.velocity += p.gunPitch * aimGunScale * heatBoost;
    weaponYaw.velocity += rattle * p.gunYaw * aimGunScale * heatBoost;
    weaponRoll.velocity +=
        (altSign * 0.65 + rattle * 0.35) * p.gunRoll * aimGunScale;
    weaponRise.velocity += p.gunRise * aimGunScale;
    weaponJoltX.velocity += swaySign * p.gunJoltX * aimGunScale;

    _sprayHeat = math.min(2.0, _sprayHeat + 0.24);
  }

  void step(double dt) {
    _sprayHeat *= math.exp(-5.0 * dt);
    pitch.step(dt, 17);
    yaw.step(dt, 18);
    roll.step(dt, 22);
    fovKick.step(dt, 20);
    kick.step(dt, 24);
    weaponPitch.step(dt, 21);
    weaponYaw.step(dt, 25);
    weaponRoll.step(dt, 23);
    weaponRise.step(dt, 25);
    weaponJoltX.step(dt, 27);
  }

  Vector3 direction(
    double playerYaw,
    double playerPitch, {
    double alpha = 1.0,
  }) {
    final y = playerYaw + yaw.at(alpha);
    final p = (playerPitch + pitch.at(alpha)).clamp(-1.53, 1.53);
    return Vector3(
      math.sin(y) * math.cos(p),
      math.sin(p),
      math.cos(y) * math.cos(p),
    );
  }

  void reset() {
    _sprayHeat = 0;
    pitch.reset();
    yaw.reset();
    roll.reset();
    fovKick.reset();
    kick.reset();
    weaponPitch.reset();
    weaponYaw.reset();
    weaponRoll.reset();
    weaponRise.reset();
    weaponJoltX.reset();
  }
}
