import 'package:aasha_saathi/app/assistant_controller.dart';
import 'package:aasha_saathi/localization/strings.dart';
import 'package:aasha_saathi/models/models.dart';
import 'package:aasha_saathi/providers/voice/voice_provider.dart';
import 'package:aasha_saathi/providers/voice/wav.dart';
import 'dart:typed_data';
import 'package:aasha_saathi/services/repository.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

class BrokenVoice extends DemoVoiceProvider {
  @override
  Future<void> speak(String text, SpeechOptions options) async =>
      throw VoiceException(VoiceError.network);
}

void main() {
  for (final language in AppLanguage.values) {
    test('complete demo sequence persists real records (${language.name})', () async {
      final h = Harness();
      await h.demo(language);
      for (final step in DemoStep.values.where(
        (s) => s != DemoStep.reset && s != DemoStep.summary,
      )) {
        await h.app.runDemo(step);
        if (step == DemoStep.lonely) expect(h.repo.moods.single.mood, Mood.low);
        if (step == DemoStep.chalisa) expect(h.app.reply, contains('जय हनुमान'));
        if (step == DemoStep.gita) expect(h.app.reply, contains('कर्मण्येवाधिकारस्ते'));
        if (step == DemoStep.chest) expect(h.app.emergency.active!.concernKey, 'concern_chest');
        if (step == DemoStep.dizzy) expect(h.app.emergency.active!.concernKey, 'concern_dizzy');
      }
      await h.app.runDemo(DemoStep.summary);

      final restored = Repository(h.store, h.clock.call);
      final bp = restored.medicineEvents.firstWhere((e) => e.medicineId == 'm-bp');
      expect(bp.status, DoseStatus.taken);
      expect(restored.medicineEvents.where((e) => e.status == DoseStatus.missed), hasLength(1));
      expect(restored.scams.map((s) => s.risk), [ScamRisk.suspicious, ScamRisk.suspicious]);
      expect(restored.emergencies, hasLength(2));
      expect(restored.summaries.single.taken, 1);
      expect(restored.summaries.single.missed, 1);
      expect(restored.summaries.single.suspiciousMessages, 2);
      expect(restored.alerts, isNotEmpty);
      expect(restored.alerts.every((a) => a.simulated), isTrue);
    });
  }

  test('reset restores clean demo data', () async {
    final h = Harness();
    await h.demo();
    await h.app.runDemo(DemoStep.otp);
    await h.app.runDemo(DemoStep.reset);
    expect(h.repo.scams, isEmpty);
    expect(h.repo.alerts, isEmpty);
    expect(h.repo.profile.name, 'Lakshmi');
    expect(h.app.engine.context.turns, isEmpty);
  });

  test('demo works just before and after midnight', () async {
    for (final start in [DateTime(2026, 11, 30, 23, 59), DateTime(2026, 11, 30, 0, 1)]) {
      final h = Harness(start: start);
      await h.demo();
      await h.app.runDemo(DemoStep.reminder);
      await h.app.runDemo(DemoStep.confirm);
      await h.app.runDemo(DemoStep.missed);
      expect(
        h.repo.medicineEvents.where((e) => e.status == DoseStatus.taken),
        hasLength(1),
        reason: '$start',
      );
    }
  });

  test('voice input goes through the same pipeline', () async {
    final h = Harness();
    await h.demo();
    h.voice.scripted.add('I took my BP tablet');
    await h.app.toggleListening();
    await Future<void>.delayed(Duration.zero);
    expect(h.repo.medicineEvents.where((e) => e.status == DoseStatus.taken), hasLength(1));
  });

  test('microphone failure shows a plain explanation', () async {
    final h = Harness();
    await h.demo();
    await h.app.toggleListening();
    expect(h.app.phase, AssistantPhase.idle);
    expect(h.app.noticeKey, 'errMic');
  });

  test('cloud voice failure falls back to the device voice', () async {
    final h = Harness();
    await h.demo();
    h.app.cloudVoice = BrokenVoice();
    h.repo.settings
      ..demoMode = false
      ..preferGnaniVoice = true;
    await h.app.speak('hello');
    expect(h.voice.spoken, ['hello']);
    expect(h.app.useCloudVoice, isFalse);
  });

  test('a reminder never interrupts an open microphone', () async {
    final h = Harness();
    await h.demo();
    h.app.phase = AssistantPhase.listening;
    await h.app.onTick();
    expect(h.app.reply, isEmpty);
    expect(h.repo.medicineEvents.every((e) => e.reminderCount == 0), isTrue);
  });

  test('storage failure is surfaced and the app keeps working', () async {
    final h = Harness();
    await h.demo();
    h.store.failWrites = true;
    await h.app.handleUtterance('hello');
    expect(h.app.noticeKey, 'errStorage');
    expect(h.app.reply, isNotEmpty);
  });

  test('corrupt stored data does not crash startup', () {
    final h = Harness();
    h.store.data['medicines'] = '{broken';
    h.repo.load();
    expect(h.repo.storageError, isTrue);
    expect(h.repo.medicines, isEmpty);
  });

  test('WAV header describes 16 kHz mono PCM', () {
    final wav = wavFromPcm16(Uint8List(320), 16000);
    expect(wav.length, 364);
    expect(String.fromCharCodes(wav.sublist(0, 4)), 'RIFF');
    expect(ByteData.sublistView(wav).getUint32(24, Endian.little), 16000);
    expect(ByteData.sublistView(wav).getUint32(40, Endian.little), 320);
  });

  group('localization', () {
    final placeholder = RegExp(r'\{\w+\}');
    test('every language has every key', () {
      final keys = Strings.tables[AppLanguage.en]!.keys.toSet();
      for (final table in Strings.tables.values) {
        expect(table.keys.toSet(), keys);
        expect(table.values.where((v) => v.trim().isEmpty && v != ''), isEmpty);
      }
    });
    test('placeholders match across languages', () {
      final en = Strings.tables[AppLanguage.en]!;
      Set<String> of(String s) => placeholder.allMatches(s).map((m) => m[0]!).toSet();
      for (final table in Strings.tables.values) {
        for (final key in en.keys) {
          expect(of(table[key]!), of(en[key]!), reason: key);
        }
      }
    });
    test('morning greetings match the required wording', () {
      final morning = DateTime(2026, 1, 1, 8);
      String g(AppLanguage l) => Strings(l).greeting(GreetingStyle.amma, 'x', morning);
      expect(g(AppLanguage.te), 'శుభోదయం అమ్మా! ఈ రోజు ఎలా ఉన్నారు?');
      expect(g(AppLanguage.hi), 'सुप्रभात अम्मा! आज आप कैसी हैं?');
      expect(
        Strings(AppLanguage.en).greeting(GreetingStyle.byName, '', morning),
        'Good morning! How are you feeling today?',
      );
    });
  });
}
