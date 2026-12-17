import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ridesync_app/main.dart';

void main() {
  testWidgets('RideSyncApp smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: RideSyncApp(),
      ),
    );
    expect(find.byType(RideSyncApp), findsOneWidget);
  });
}
