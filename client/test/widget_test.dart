import 'package:flutter_test/flutter_test.dart';
import 'package:protocol106_client/main.dart';

void main() {
  testWidgets('Application starts in the game lobby with play and settings', (
    tester,
  ) async {
    await tester.pumpWidget(const Protocol106App());
    expect(find.text('PROTOCOL'), findsOneWidget);
    expect(find.text('106'), findsOneWidget);
    expect(find.text('PLAY GAME  →'), findsOneWidget);
    expect(find.text('SETTINGS'), findsOneWidget);
    await tester.tap(find.text('PLAY GAME  →'));
    await tester.pumpAndSettle();
    expect(find.text('DEPLOYMENT'), findsOneWidget);
    expect(find.text('TACTICAL RANGE'), findsOneWidget);
    expect(find.textContaining('DEATHMATCH'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
