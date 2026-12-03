import '../../../core/audio/game_audio.dart';
import 'weapon_state.dart';

/// Normalized time is shared by the animation, hands and reload foley.
class ReloadBeat {
  const ReloadBeat(this.time, this.cue);
  final double time;
  final SoundCue cue;
}

List<ReloadBeat> reloadBeats(WeaponType type) => switch (type) {
  WeaponType.rifle => const [
    ReloadBeat(.18, SoundCue.m4Out),
    ReloadBeat(.58, SoundCue.m4In),
    ReloadBeat(.82, SoundCue.m4Bolt),
  ],
  WeaponType.carbine => const [
    ReloadBeat(.18, SoundCue.ak47Out),
    ReloadBeat(.58, SoundCue.ak47In),
    ReloadBeat(.82, SoundCue.ak47Bolt),
  ],
  WeaponType.pistol => const [
    ReloadBeat(.18, SoundCue.pistolOut),
    ReloadBeat(.58, SoundCue.pistolIn),
    ReloadBeat(.82, SoundCue.pistolBolt),
  ],
  WeaponType.smg => const [
    ReloadBeat(.18, SoundCue.p90Out),
    ReloadBeat(.58, SoundCue.p90In),
    ReloadBeat(.82, SoundCue.p90Bolt),
  ],
  WeaponType.sniper => const [
    ReloadBeat(.18, SoundCue.scoutOut),
    ReloadBeat(.58, SoundCue.scoutIn),
    ReloadBeat(.82, SoundCue.scoutBolt),
  ],
  WeaponType.shotgun => const [
    ReloadBeat(.23, SoundCue.shotgunShell),
    ReloadBeat(.40, SoundCue.shotgunShell),
    ReloadBeat(.57, SoundCue.shotgunShell),
    ReloadBeat(.74, SoundCue.shotgunShell),
    ReloadBeat(.88, SoundCue.shotgunPump),
  ],
  WeaponType.unarmed => const [],
};
