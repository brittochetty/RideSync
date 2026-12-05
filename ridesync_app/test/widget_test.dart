import 'package:flutter_test/flutter_test.dart';
import 'package:ridesync_app/main.dart';

void main() {
  testWidgets('RideSyncApp smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const RideSyncApp());
    expect(find.text('Cockpit V1'), findsOneWidget);
  });
}
