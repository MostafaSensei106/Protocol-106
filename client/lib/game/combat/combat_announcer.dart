/// Simulation-time announcements. A round result supersedes queued medals.
enum Announcement {
  firstBlood('FIRST BLOOD', 'The first elimination'),
  doubleKill('DOUBLE KILL', 'Two eliminations in quick succession'),
  tripleKill('TRIPLE KILL', 'Three eliminations in quick succession'),
  multiKill('MULTI KILL', 'Four eliminations in quick succession'),
  rampage('RAMPAGE', 'Five eliminations in quick succession'),
  dominating('DOMINATING', 'Six eliminations in quick succession'),
  unstoppable('UNSTOPPABLE', 'Seven eliminations in quick succession'),
  annihilation('ANNIHILATION', 'Eight eliminations in quick succession'),
  eradication('ERADICATION', 'Nine eliminations in quick succession'),
  godlike('GODLIKE', 'Unbroken elimination streak'),
  terroristsWin('TERRORISTS WIN', 'Attackers won the round'),
  counterTerroristsWin('COUNTER-TERRORISTS WIN', 'Defenders won the round');

  const Announcement(this.title, this.subtitle);
  final String title, subtitle;
  bool get roundResult => index >= terroristsWin.index;
}

final class CombatAnnouncer {
  static const streakWindow = 4.0;
  final _pending = <({Announcement kind, int streak})>[];
  Announcement? current;
  int currentStreak = 0, sequence = 0;
  double remaining = 0, _clock = 0, _lastKill = -100, _voiceCooldown = 0;
  int _kills = 0, _streak = 0;
  void Function(Announcement)? onAnnounce;

  bool get canPlayCallout => _voiceCooldown == 0 && _pending.isEmpty;

  String get currentSubtitle {
    final active = current;
    if (active == null) return '';
    if (active == Announcement.godlike && currentStreak >= 10) {
      return '$currentStreak eliminations in quick succession';
    }
    return active.subtitle;
  }

  void reset() {
    _pending.clear();
    current = null;
    currentStreak = 0;
    remaining = _clock = _voiceCooldown = 0;
    _lastKill = -100;
    _kills = _streak = 0;
  }

  bool kill() {
    _streak = _clock - _lastKill <= streakWindow ? _streak + 1 : 1;
    _lastKill = _clock;
    _kills++;
    final announcement = _kills == 1
        ? Announcement.firstBlood
        : switch (_streak) {
            2 => Announcement.doubleKill,
            3 => Announcement.tripleKill,
            4 => Announcement.multiKill,
            5 => Announcement.rampage,
            6 => Announcement.dominating,
            7 => Announcement.unstoppable,
            8 => Announcement.annihilation,
            9 => Announcement.eradication,
            >= 10 => Announcement.godlike,
            _ => null,
          };
    if (announcement == null) return false;
    // Keep first blood if it has not played; coalesce later streak upgrades.
    _pending.removeWhere((entry) => entry.kind != Announcement.firstBlood);
    _pending.add((kind: announcement, streak: _streak));
    return true;
  }

  void finish({required bool attackersWon}) {
    _pending.clear();
    _show(
      attackersWon
          ? Announcement.terroristsWin
          : Announcement.counterTerroristsWin,
      streak: 0,
    );
    remaining = 5;
  }

  void advance(double dt) {
    if (!dt.isFinite || dt <= 0) return;
    _clock += dt;
    remaining = (remaining - dt).clamp(0, 5);
    _voiceCooldown = (_voiceCooldown - dt).clamp(0, 5);
    if (_voiceCooldown == 0 && _pending.isNotEmpty) {
      final next = _pending.removeAt(0);
      _show(next.kind, streak: next.streak);
    }
    if (remaining == 0) {
      current = null;
      currentStreak = 0;
    }
  }

  void _show(Announcement value, {required int streak}) {
    current = value;
    currentStreak = streak;
    sequence++;
    remaining = value.roundResult ? 5 : 2.6;
    _voiceCooldown = value.roundResult ? 5 : 1.5;
    onAnnounce?.call(value);
  }
}
