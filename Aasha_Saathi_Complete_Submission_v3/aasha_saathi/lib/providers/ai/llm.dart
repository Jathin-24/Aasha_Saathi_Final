import 'dart:convert';

import 'package:aasha_saathi/models/models.dart';
import 'package:aasha_saathi/providers/ai/intent.dart';

/// Short rolling context. Held in memory only.
class ConversationContext {
  static const maxTurns = 6;
  final List<({bool fromElder, String text})> turns = [];

  void add(bool fromElder, String text) {
    turns.add((fromElder: fromElder, text: text));
    while (turns.length > maxTurns) {
      turns.removeAt(0);
    }
  }

  void clear() => turns.clear();

  List<Map<String, String>> toJson() => [
    for (final t in turns) {'role': t.fromElder ? 'user' : 'assistant', 'text': t.text},
  ];
}

/// A cloud model. Returns the model's raw text, which is untrusted.
abstract class LlmProvider {
  Future<String> complete({
    required String utterance,
    required AppLanguage language,
    required List<Map<String, String>> history,
  });
}

class InvalidLlmResponse implements Exception {
  InvalidLlmResponse(this.reason);
  final String reason;
  @override
  String toString() => 'InvalidLlmResponse: $reason';
}

/// Strict schema check. Anything unexpected rejects the whole reply.
class LlmResponseValidator {
  static const maxReplyLength = 600;

  static const _wireIntents = <String, Intent>{
    'greet': Intent.greet,
    'confirm_medicine_taken': Intent.confirmMedicine,
    'medicine_not_taken': Intent.medicineNotTaken,
    'medicine_schedule': Intent.medicineSchedule,
    'missed_medicines': Intent.missedMedicines,
    'dose_advice': Intent.doseAdvice,
    'check_suspicious_message': Intent.checkScam,
    'emergency': Intent.emergency,
    'mood': Intent.mood,
    'spiritual_content': Intent.spiritual,
    'guardian_contacts': Intent.contacts,
    'daily_summary': Intent.dailySummary,
    'thanks': Intent.thanks,
    'chat': Intent.chat,
    'clarify': Intent.chat,
    'unknown': Intent.unknown,
  };

  static const _actionFor = <Intent, AppTool>{
    Intent.confirmMedicine: AppTool.confirmMedicineTaken,
    Intent.medicineSchedule: AppTool.getMedicineSchedule,
    Intent.missedMedicines: AppTool.getMissedMedicines,
    Intent.checkScam: AppTool.checkSuspiciousMessage,
    Intent.emergency: AppTool.createEmergencyEvent,
    Intent.mood: AppTool.createMoodEvent,
    Intent.spiritual: AppTool.retrieveSpiritualContent,
    Intent.contacts: AppTool.getGuardianContacts,
    Intent.dailySummary: AppTool.createDailySummary,
  };

  /// Free text must not give medical instructions or claim that something was
  /// done in the outside world.
  static final _unsafeReply = RegExp(
    r"\b(\d+\s?(mg|ml|mcg|units?)|dos(e|age)|double|skip (your|the)|stop taking|take (an? )?(extra|another|more|two))\b|\b(i('ve| have)? (called|phoned|messaged|sent|informed|notified|alerted)|ambulance is (coming|on)|help is on the way|definitely safe|is (completely |100% )?safe)\b|\b\d+\s?(गोली|మాత్రలు)|खुराक|మోతాదు|(फ़ोन|कॉल|संदेश) (कर|भेज) (दिया|दी)|(కాల్|సందేశం) (చేశాను|పంపాను)",
    caseSensitive: false,
    unicode: true,
  );

  /// A blocklist cannot catch every claim or instruction, so free text that so
  /// much as mentions these topics is replaced by a fixed template.
  static final _sensitiveTopic = RegExp(
    r"\b(medicines?|tablets?|pills?|capsules?|insulin|dawai|goli|mandu\w*|take (it|one|two|both|the|your)|call(ed|ing)?|phon(e|ed|ing)|messag\w*|sent|inform\w*|notif\w*|alert\w*|ambulance|help is|coming|recorded|marked|safe|genuine|link|click|otp|pay(ment)?|money|bank)\b|दवा|गोली|गोलि|फ़ोन|फोन|कॉल|संदेश|बता दिया|सुरक्षित|लिंक|पैसे|మందు|మాత్ర|టాబ్లెట్|ఫోన్|కాల్|సందేశం|తెలియజేశా|సురక్షిత|లింక్|డబ్బు",
    caseSensitive: false,
    unicode: true,
  );

  ParsedIntent validate(String raw) {
    var text = raw.trim();
    final fenced = RegExp(r'^```(?:json)?\s*([\s\S]*?)\s*```$').firstMatch(text);
    if (fenced != null) text = fenced.group(1)!;
    final Object? decoded;
    try {
      decoded = jsonDecode(text);
    } on FormatException {
      throw InvalidLlmResponse('not JSON');
    }
    if (decoded is! Map<String, dynamic>) throw InvalidLlmResponse('not an object');

    final intent = _wireIntents[decoded['intent']];
    if (intent == null) throw InvalidLlmResponse('unknown intent');

    final language = decoded['language'];
    if (language != null && !AppLanguage.values.any((l) => l.name == language)) {
      throw InvalidLlmResponse('unsupported language');
    }

    final actionName = decoded['action'];
    AppTool? action;
    if (actionName != null && actionName != 'none') {
      action = actionName is String ? AppTool.fromWire(actionName) : null;
      if (action == null) throw InvalidLlmResponse('unknown action');
      if (_actionFor[intent] != action) throw InvalidLlmResponse('action does not match intent');
    }

    final entities = <String, String>{};
    final rawEntities = decoded['entities'] ?? <String, dynamic>{};
    if (rawEntities is! Map) throw InvalidLlmResponse('bad entities');
    for (final e in rawEntities.entries) {
      final v = e.value;
      if (e.key is String && v is String && v.length <= 80) entities[e.key as String] = v;
    }

    final confirm = decoded['requires_confirmation'] ?? false;
    if (confirm is! bool) throw InvalidLlmResponse('bad requires_confirmation');

    final response = decoded['response'];
    if (response is! String || response.trim().isEmpty || response.length > maxReplyLength) {
      throw InvalidLlmResponse('bad response text');
    }
    return ParsedIntent(
      intent,
      action: _actionFor[intent],
      entities: entities,
      requiresConfirmation: confirm,
      response: _unsafeReply.hasMatch(response) || _sensitiveTopic.hasMatch(response)
          ? null
          : response.trim(),
      fromCloud: true,
    );
  }
}
