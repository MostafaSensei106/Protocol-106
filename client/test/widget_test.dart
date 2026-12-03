import 'package:flutter_test/flutter_test.dart';
import 'package:protocol106_client/main.dart';

void main() {
  testWidgets('Native client starts', (tester) async {
    await tester.pumpWidget(const Protocol106App());
    expect(find.text('Protocol 106'), findsOneWidget);
  });
}
