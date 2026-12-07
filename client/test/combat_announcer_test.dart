import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:protocol106_client/features/training/game/training_state.dart';
import 'package:protocol106_client/features/training/presentation/combat_banner.dart';
import 'package:protocol106_client/game/combat/combat_announcer.dart';

void main() {
  test(
    'First blood and streak upgrades use simulation time without overlapping voices',
    () {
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
    },
  );

  test(
    'Streaks escalate past rampage and keep repeating with unique sequences',
    () {
      final events = <Announcement>[];
      final announcer = CombatAnnouncer()..onAnnounce = events.add;
      announcer.kill();
      announcer.advance(2);
      for (var streak = 2; streak <= 11; streak++) {
        announcer.kill();
        announcer.advance(1.6);
      }
      expect(events, [
        Announcement.firstBlood,
        Announcement.doubleKill,
        Announcement.tripleKill,
        Announcement.multiKill,
        Announcement.rampage,
        Announcement.dominating,
        Announcement.unstoppable,
        Announcement.annihilation,
        Announcement.eradication,
        Announcement.godlike,
        Announcement.godlike,
      ]);
      expect(announcer.currentStreak, 11);
      expect(announcer.sequence, 11);
      expect(
        announcer.currentSubtitle,
        '11 eliminations in quick succession',
      );
    },
  );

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

  testWidgets(
    'CombatBanner renders distinct animated emblems across all streak tiers',
    (tester) async {
      final cases = [
        (Announcement.firstBlood, 1, 'FIRST STRIKE', 1),
        (Announcement.tripleKill, 3, '3× STREAK', 2),
        (Announcement.multiKill, 4, '4× MULTI KILL', 3),
        (Announcement.rampage, 5, '5× RAMPAGE', 4),
        (Announcement.dominating, 6, '6× DOMINATING', 5),
        (Announcement.unstoppable, 7, '7× UNSTOPPABLE', 6),
        (Announcement.annihilation, 8, '8× ANNIHILATION', 7),
        (Announcement.eradication, 9, '9× ERADICATION', 8),
        (Announcement.godlike, 11, '11× OVERDRIVE', 9),
      ];
      for (final item in cases) {
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(size: Size(800, 600)),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Stack(
                children: [
                  CombatBanner(
                    state: TrainingState(
                      bannerTitle: item.$1.title,
                      bannerSubtitle: item.$1.subtitle,
                      bannerTime: 2.0,
                      bannerKind: item.$1,
                      bannerStreak: item.$2,
                      bannerSequence: item.$4,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.text(item.$1.title), findsOneWidget);
        expect(find.text(item.$3), findsOneWidget);
        expect(find.byType(CustomPaint), findsWidgets);
        expect(tester.takeException(), isNull);
      }

      // Repeated GODLIKE trigger with higher sequence re-runs animation cleanly.
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(size: Size(800, 600)),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Stack(
              children: [
                CombatBanner(
                  state: TrainingState(
                    bannerTitle: Announcement.godlike.title,
                    bannerSubtitle: '12 eliminations in quick succession',
                    bannerTime: 2.5,
                    bannerKind: Announcement.godlike,
                    bannerStreak: 12,
                    bannerSequence: 10,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('12×'), findsOneWidget);
      expect(find.text('12× OVERDRIVE'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
