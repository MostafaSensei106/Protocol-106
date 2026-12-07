import 'weapon_state.dart';
import 'animation_profile.dart';

double reloadBlend(double t, double from, double to) {
  final x = ((t - from) / (to - from)).clamp(0.0, 1.0);
  return x * x * (3 - 2 * x);
}

class ReloadMotion {
  const ReloadMotion(this.lower, this.roll, this.tilt);
  final double lower, roll, tilt;
  static ReloadMotion sample(double t, WeaponType type) {
    final lift = reloadBlend(t, 0, .13) * (1 - reloadBlend(t, .84, 1));
    final seat = reloadBlend(t, .56, .62) * (1 - reloadBlend(t, .62, .69));
    final tube =
        type != WeaponType.unarmed &&
        WeaponAnimationProfile.forWeapon(type).cartridgeReload;
    return ReloadMotion(
      lift * (tube ? .025 : .04) - seat * .012,
      lift * (tube ? .18 : -.32),
      lift * (tube ? .09 : -.10) + seat * .035,
    );
  }
}
