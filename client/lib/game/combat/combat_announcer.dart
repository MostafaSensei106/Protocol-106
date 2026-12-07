/// Simulation-time announcements. A round result supersedes queued medals.
enum Announcement {
  firstBlood('FIRST BLOOD', 'The first elimination'),
  doubleKill('DOUBLE KILL', 'Two eliminations in quick succession'),
  tripleKill('TRIPLE KILL', 'Three eliminations in quick succession'),
  multiKill('MULTI KILL', 'Four or more eliminations in quick succession'),
  terroristsWin('TERRORISTS WIN', 'Attackers won the round'),
  counterTerroristsWin('COUNTER-TERRORISTS WIN', 'Defenders won the round');

  const Announcement(this.title, this.subtitle);
  final String title, subtitle;
  bool get roundResult => index >= terroristsWin.index;
}

final class CombatAnnouncer {
  static const streakWindow = 4.0;
  final _pending = <Announcement>[];
  Announcement? current;
  double remaining = 0, _clock = 0, _lastKill = -100, _voiceCooldown = 0;
  int _kills = 0, _streak = 0;
  void Function(Announcement)? onAnnounce;

  void reset() {
    _pending.clear();
    current = null;
    remaining = _clock = _voiceCooldown = 0;
    _lastKill = -100;
    _kills = _streak = 0;
  }

  void kill() {
    _streak = _clock - _lastKill <= streakWindow ? _streak + 1 : 1;
    _lastKill = _clock;
    _kills++;
    final announcement = _kills == 1
        ? Announcement.firstBlood
        : switch (_streak) {
            2 => Announcement.doubleKill,
            3 => Announcement.tripleKill,
            >= 4 => Announcement.multiKill,
            _ => null,
          };
    if (announcement == null) return;
    // Keep first blood if it has not played; coalesce later streak upgrades.
    _pending.removeWhere((entry) => entry != Announcement.firstBlood);
    _pending.add(announcement);
  }

  void finish({required bool attackersWon}) {
    _pending.clear();
    _show(
      attackersWon
          ? Announcement.terroristsWin
          : Announcement.counterTerroristsWin,
    );
    remaining = 5;
  }

  void advance(double dt) {
    if (!dt.isFinite || dt <= 0) return;
    _clock += dt;
    remaining = (remaining - dt).clamp(0, 5);
    _voiceCooldown = (_voiceCooldown - dt).clamp(0, 5);
    if (_voiceCooldown == 0 && _pending.isNotEmpty) _show(_pending.removeAt(0));
    if (remaining == 0) current = null;
  }

  void _show(Announcement value) {
    current = value;
    remaining = value.roundResult ? 5 : 2.4;
    _voiceCooldown = value.roundResult ? 5 : 1.8;
    onAnnounce?.call(value);
  }
}
