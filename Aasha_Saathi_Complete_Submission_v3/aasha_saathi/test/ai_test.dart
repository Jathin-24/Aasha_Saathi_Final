import 'dart:convert';

import 'package:aasha_saathi/models/models.dart';
import 'package:aasha_saathi/providers/ai/intent.dart';
import 'package:aasha_saathi/providers/ai/llm.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

String llmJson(
  String intent, {
  String? action,
  String response = 'Okay.',
  Map<String, String> entities = const {},
}) => jsonEncode({
  'intent': intent,
  'language': 'en',
  'entities': entities,
  'action': action,
  'requires_confirmation': false,
  'response': response,
});

void main() {
  final validator = LlmResponseValidator();

  test('valid structured output is accepted', () {
    final r = validator.validate(
      llmJson('confirm_medicine_taken', action: 'confirm_medicine_taken'),
    );
    expect(r.intent, Intent.confirmMedicine);
    expect(r.action, AppTool.confirmMedicineTaken);
  });

  for (final bad in <String, String>{
    'not JSON': 'sure, I will do that',
    'array': '[1,2]',
    'unknown intent': llmJson('delete_all_files'),
    'unknown tool': llmJson('chat', action: 'call_phone'),
    'mismatched tool': llmJson('chat', action: 'confirm_medicine_taken'),
    'empty response': llmJson('chat', response: ''),
    'oversized response': llmJson('chat', response: 'a' * 601),
    'bad language': '{"intent":"chat","language":"xx","response":"hi"}',
  }.entries) {
    test('invalid LLM output is rejected: ${bad.key}', () {
      expect(() => validator.validate(bad.value), throwsA(isA<InvalidLlmResponse>()));
    });
  }

  for (final unsafe in [
    'You can take an extra tablet today.',
    'Take 5 mg more.',
    'I have called your son.',
    'This message is definitely safe.',
    'Help is on the way.',
  ]) {
    test('unsafe free text is dropped: $unsafe', () {
      expect(validator.validate(llmJson('chat', response: unsafe)).response, isNull);
    });
  }

  test('open conversation uses the cloud reply and keeps short context', () async {
    final llm = FakeLlm(llmJson('chat', response: 'Tell me about your garden.'));
    final h = Harness(llm: llm);
    await h.demo();
    h.repo.settings
      ..demoMode = false
      ..useCloudAi = true;
    for (var i = 0; i < 5; i++) {
      await h.app.handleUtterance('my roses bloomed $i');
    }
    expect(h.app.reply, 'Tell me about your garden.');
    expect(h.app.engine.context.turns, hasLength(6));
  });

  test('Demo Mode never calls the cloud', () async {
    final llm = FakeLlm(llmJson('chat'));
    final h = Harness(llm: llm);
    await h.demo();
    h.repo.settings.useCloudAi = true;
    await h.app.handleUtterance('tell me a story');
    expect(llm.calls, 0);
  });

  for (final failure in ['network', 'garbage']) {
    test('falls back to offline rules on $failure failure', () async {
      final llm = FakeLlm('garbage')..fail = failure == 'network';
      final h = Harness(llm: llm);
      await h.demo();
      h.repo.settings
        ..demoMode = false
        ..useCloudAi = true;
      await h.app.handleUtterance('When is my medicine?');
      expect(h.app.noticeKey, 'aiFallback');
      expect(h.app.reply, contains('BP tablet'));
    });
  }

  test('a cloud model alone cannot record a dose; it must be confirmed', () async {
    final llm = FakeLlm(
      llmJson('confirm_medicine_taken', action: 'confirm_medicine_taken', entities: {'type': 'bp'}),
    );
    final h = Harness(llm: llm);
    await h.demo();
    h.repo.settings
      ..demoMode = false
      ..useCloudAi = true;
    await h.app.handleUtterance('that thing from the strip is finished now');
    bool taken() => h.repo.medicineEvents.any((e) => e.status == DoseStatus.taken);
    expect(llm.calls, 1);
    expect(taken(), isFalse);
    await h.app.handleUtterance('yes');
    expect(taken(), isTrue);
  });

  test('emergency wording never waits for or depends on the cloud', () async {
    final llm = FakeLlm(llmJson('chat', response: 'That is nice.'));
    final h = Harness(llm: llm);
    await h.demo();
    h.repo.settings
      ..demoMode = false
      ..useCloudAi = true;
    await h.app.handleUtterance('I have chest pain');
    expect(llm.calls, 0);
    expect(h.app.emergency.active, isNotNull);
  });

  test('a stale "yes" does not confirm a dose', () async {
    final h = Harness();
    await h.demo();
    await h.app.onTick(); // asks about the due dose
    await h.app.handleUtterance('tell me a Gita verse');
    await h.app.handleUtterance('yes');
    expect(h.repo.medicineEvents.any((e) => e.status == DoseStatus.taken), isFalse);
  });

  test('"yes" right after a reminder confirms that dose', () async {
    final h = Harness();
    await h.demo();
    await h.app.onTick();
    await h.app.handleUtterance('yes');
    expect(h.repo.medicineEvents.where((e) => e.status == DoseStatus.taken), hasLength(1));
  });
}
