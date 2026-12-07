import 'package:flutter_test/flutter_test.dart';
import 'package:protocol106_client/game/combat/combat_announcer.dart';

void main() {
  test('First blood and streak upgrades use simulation time without overlapping voices', () {
    final events = <Announcement>[];
    final announcer = CombatAnnouncer()..onAnnounce = events.add;
    announcer.kill();
    announcer.advance(.01);
    expect(events, [Announcement.firstBlood]);
    announcer.kill();
    announcer.kill();
    announcer.advance(.5);
    expect(events.length, 1);
    announcer.advance(1.4);
    expect(events.last, Announcement.tripleKill);
    announcer.kill();
    announcer.advance(2);
    expect(events.last, Announcement.multiKill);
    announcer.advance(5);
    announcer.kill();
    announcer.advance(.1);
    expect(events.length, 3);
    announcer.reset();
    announcer.kill();
    announcer.advance(.01);
    expect(events.last, Announcement.firstBlood);
  });

  test('Round winner interrupts medals and clears queued announcements', () {
    final events = <Announcement>[];
    final announcer = CombatAnnouncer()..onAnnounce = events.add;
    announcer.kill();
    announcer.kill();
    announcer.finish(attackersWon: false);
    expect(events, [Announcement.counterTerroristsWin]);
    expect(announcer.current?.title, 'COUNTER-TERRORISTS WIN');
    announcer.advance(5);
    expect(announcer.current, isNull);
    expect(events.length, 1);
    announcer.finish(attackersWon: true);
    expect(events.last, Announcement.terroristsWin);
    announcer.advance(double.nan);
    expect(announcer.remaining, 5);
  });
}
