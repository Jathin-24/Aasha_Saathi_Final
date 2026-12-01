// Run on a device or emulator: flutter test integration_test
import 'package:aasha_saathi/main.dart' as app;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('real startup, demo profile, and a demo step', (tester) async {
    await app.main();
    await tester.pump(const Duration(seconds: 3));
    final loadDemo = find.byKey(const Key('loadDemo'));
    if (loadDemo.evaluate().isNotEmpty) {
      await tester.tap(loadDemo);
      await tester.pump(const Duration(seconds: 2));
    }
    expect(find.byKey(const Key('mic')), findsOneWidget);
    await tester.longPress(find.byKey(const Key('logo')));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byKey(const Key('demo-greeting')), findsOneWidget);
  });
}
