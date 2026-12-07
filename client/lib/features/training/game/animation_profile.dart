import 'package:vector_math/vector_math.dart';

import 'weapon_state.dart';

enum AnimationFamily { rifle, pistol, smg, sniper, shotgun }

enum ReloadHandStyle { magazine, receiver, shells }

/// Family behavior plus authored weapon alignment. Optional clips are explicit:
/// the bundled zero-duration grip_vgrip poses are not reload animations.
final class WeaponAnimationProfile {
  const WeaponAnimationProfile({
    required this.family,
    required this.sight,
    this.handStyle = ReloadHandStyle.magazine,
    this.adsDistance = .30,
    this.breathingAmplitude = .0025,
    this.supportArmOffset = const [0, 0, 0],
    this.idleClip,
    this.reloadClip,
  });
  final AnimationFamily family;
  final List<double> sight, supportArmOffset;
  final ReloadHandStyle handStyle;
  final double adsDistance, breathingAmplitude;
  final String? idleClip, reloadClip;
  bool get cartridgeReload => handStyle != ReloadHandStyle.magazine;
  Vector3 get sightPosition => Vector3(sight[0], sight[1], sight[2]);

  static WeaponAnimationProfile forModel(String id) => switch (id) {
    'm4a1' => const WeaponAnimationProfile(
      reloadClip: 'reload_m4a1',
      family: AnimationFamily.rifle,
      sight: [0, .2498, .255],
    ),
    'scarl' => const WeaponAnimationProfile(
      reloadClip: 'reload_scarl',
      family: AnimationFamily.rifle,
      sight: [0, .2655, .2311],
    ),
    'mp5a5' => const WeaponAnimationProfile(
      reloadClip: 'reload_mp5a5',
      family: AnimationFamily.smg,
      sight: [0, .238, .0978],
    ),
    'm1911' => const WeaponAnimationProfile(
      reloadClip: 'reload_m1911',
      family: AnimationFamily.pistol,
      sight: [0, .1297, .1299],
      adsDistance: .38,
      breathingAmplitude: .0018,
    ),
    'm24' => const WeaponAnimationProfile(
      reloadClip: 'reload_m24',
      supportArmOffset: [0, -.18, .08],
      family: AnimationFamily.sniper,
      sight: [0, .21, .06],
      handStyle: ReloadHandStyle.receiver,
    ),
    'shotgun' => const WeaponAnimationProfile(
      reloadClip: 'reload_shotgun',
      family: AnimationFamily.shotgun,
      sight: [0, .16, 0],
      handStyle: ReloadHandStyle.shells,
    ),
    _ => throw ArgumentError('Unknown viewmodel profile $id'),
  };
  static WeaponAnimationProfile forWeapon(WeaponType type) {
    if (type == WeaponType.unarmed) {
      throw ArgumentError('Unarmed has no viewmodel');
    }
    return forModel(type.model.substring(3));
  }
}
