import 'package:aasha_saathi/app/app.dart';
import 'package:aasha_saathi/app/app_model.dart';
import 'package:aasha_saathi/app/router.dart';
import 'package:aasha_saathi/models/models.dart';
import 'package:aasha_saathi/providers/ai/action_dispatcher.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

Future<(Harness, AppModel)> pumpApp(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  AppLanguage language = AppLanguage.en,
  bool demo = true,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final h = Harness();
  h.repo.settings.speakReplies = false;
  if (demo) {
    await h.demo(language);
    h.repo.settings.speakReplies = false;
  } else {
    h.repo.profile = h.repo.profile.copyWith(language: language);
  }
  final model = AppModel(h.app);
  addTearDown(model.dispose);
  await tester.pumpWidget(AashaApp(model: model));
  await tester.pumpAndSettle();
  return (h, model);
}

void main() {
  testWidgets('first start shows onboarding and the demo profile opens Home', (tester) async {
    await pumpApp(tester, demo: false);
    expect(find.byKey(const Key('loadDemo')), findsOneWidget);
    await tester.tap(find.byKey(const Key('loadDemo')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('mic')), findsOneWidget);
    expect(find.byKey(const Key('demoBanner')), findsOneWidget);
  });

  testWidgets('phone uses a bottom bar with exactly five destinations', (tester) async {
    await pumpApp(tester);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationDestination), findsNWidgets(5));
    expect(tester.getSize(find.byKey(const Key('mic'))).width, greaterThanOrEqualTo(140));
  });

  testWidgets('desktop uses a navigation rail', (tester) async {
    await pumpApp(tester, size: const Size(1440, 900));
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  for (final size in const [Size(320, 640), Size(412, 915), Size(800, 1280), Size(1366, 768)]) {
    for (final language in AppLanguage.values) {
      testWidgets('no layout errors at $size (${language.name}), large text', (tester) async {
        final (h, model) = await pumpApp(tester, size: size, language: language);
        h.repo.settings.textScale = 1.5;
        h.repo.settings.guardianMode = true;
        for (final d in AppDestination.values) {
          model.go(d);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: d.name);
        }
      });
    }
  }

  testWidgets('typed command goes through the pipeline', (tester) async {
    final (h, _) = await pumpApp(tester);
    await tester.ensureVisible(find.byKey(const Key('homeInput')));
    await tester.enterText(find.byKey(const Key('homeInput')), 'I took my BP tablet');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pumpAndSettle();
    expect(h.repo.medicineEvents.any((e) => e.status == DoseStatus.taken), isTrue);
    expect(find.byKey(const Key('reply')), findsOneWidget);
  });

  testWidgets('help button, confirm and cancel', (tester) async {
    final (h, model) = await pumpApp(tester);
    model.go(AppDestination.emergency);
    await tester.pumpAndSettle();
    for (final key in ['help', 'emergencyYes', 'emergencyCancel']) {
      await tester.ensureVisible(find.byKey(Key(key)));
      await tester.tap(find.byKey(Key(key)));
      await tester.pumpAndSettle();
    }
    expect(h.repo.emergencies.single.status, EmergencyStatus.cancelled);
  });

  testWidgets('guardian area is gated; long press on logo opens demo panel', (tester) async {
    final (_, model) = await pumpApp(tester);
    model.go(AppDestination.guardian);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('openSettings')), findsNothing);
    await tester.tap(find.byKey(const Key('enterGuardian')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('openSettings')), findsOneWidget);
    await tester.longPress(find.byKey(const Key('logo')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('demo-greeting')), findsOneWidget);
  });

  test('browser paths map to destinations', () {
    for (final e in destinationPaths.entries) {
      expect(destinationFor(Uri.parse(e.value)), e.key);
    }
    expect(destinationFor(Uri.parse('/nope')), AppDestination.home);
  });
}
