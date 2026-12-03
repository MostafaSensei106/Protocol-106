import 'package:flutter_test/flutter_test.dart';
import 'package:protocol106_client/main.dart';

void main() {
  testWidgets('Launcher shows only the game name and play action', (
    tester,
  ) async {
    await tester.pumpWidget(const Protocol106App());
    expect(find.text('Protpcol 106'), findsOneWidget);
    expect(find.text('PLAY'), findsOneWidget);
    expect(find.text('RANGE SETUP'), findsNothing);
    expect(find.text('SETTINGS'), findsNothing);
    expect(find.text('SOUND TEST'), findsNothing);
    expect(find.textContaining('WASD'), findsNothing);
  });
}
