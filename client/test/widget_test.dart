import 'package:flutter_test/flutter_test.dart';
import 'package:protocol106_client/main.dart';

void main() {
  testWidgets('Training launcher starts offline and shows controls', (
    tester,
  ) async {
    await tester.pumpWidget(const Protocol106App());
    expect(find.text('PROTOCOL 106'), findsOneWidget);
    expect(find.text('ENTER THE RANGE  →'), findsOneWidget);
    expect(find.text('RANGE SETUP'), findsOneWidget);
    expect(find.textContaining('WASD'), findsOneWidget);
  });
}
