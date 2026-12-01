import 'package:aasha_saathi/models/models.dart';
import 'package:aasha_saathi/providers/ai/intent.dart';
import 'package:aasha_saathi/providers/ai/intent_parser.dart';
import 'package:aasha_saathi/providers/ai/llm.dart';

class Understanding {
  const Understanding(
    this.parsed, {
    this.cloudFailed = false,
    this.deterministic,
    this.utterance = '',
  });
  final String utterance;
  final ParsedIntent parsed;
  final bool cloudFailed;

  /// What the offline rules concluded, used to vet cloud proposals.
  final ParsedIntent? deterministic;
}

/// Routes an utterance: safety rules first, then the cloud model if enabled,
/// with the offline parser as the fallback.
class ConversationEngine {
  ConversationEngine({IntentParser? parser, this.llm, LlmResponseValidator? validator})
    : parser = parser ?? IntentParser(),
      validator = validator ?? LlmResponseValidator();

  final IntentParser parser;
  final LlmResponseValidator validator;
  LlmProvider? llm;
  final context = ConversationContext();
  static const timeout = Duration(seconds: 8);

  /// Intents the offline rules decide alone; they never wait for a network.
  static const _local = {
    Intent.emergency,
    Intent.checkScam,
    Intent.affirm,
    Intent.deny,
    Intent.doseAdvice,
    Intent.confirmMedicine,
    Intent.medicineNotTaken,
    Intent.askMedicineTaken,
  };

  Future<Understanding> understand(
    String utterance,
    AppLanguage language, {
    required bool useCloud,
  }) async {
    final local = parser.parse(utterance);
    final provider = llm;
    if (!useCloud ||
        provider == null ||
        utterance.trim().isEmpty ||
        _local.contains(local.intent)) {
      return Understanding(local, deterministic: local, utterance: utterance);
    }
    try {
      final raw = await provider
          .complete(utterance: utterance, language: language, history: context.toJson())
          .timeout(timeout);
      return Understanding(validator.validate(raw), deterministic: local, utterance: utterance);
    } catch (_) {
      return Understanding(local, cloudFailed: true, deterministic: local, utterance: utterance);
    }
  }
}
