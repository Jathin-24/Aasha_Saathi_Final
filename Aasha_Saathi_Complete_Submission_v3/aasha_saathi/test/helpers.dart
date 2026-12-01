import 'dart:io';

import 'package:aasha_saathi/app/assistant_controller.dart';
import 'package:aasha_saathi/models/models.dart';
import 'package:aasha_saathi/providers/ai/llm.dart';
import 'package:aasha_saathi/providers/voice/voice_provider.dart';
import 'package:aasha_saathi/services/key_value_store.dart';
import 'package:aasha_saathi/services/repository.dart';
import 'package:aasha_saathi/services/wellbeing_services.dart';

class FakeClock {
  FakeClock([DateTime? start]) : now = start ?? DateTime(2026, 11, 30, 9);
  DateTime now;
  DateTime call() => now;
  void advance(Duration d) => now = now.add(d);
}

class FakeLlm implements LlmProvider {
  FakeLlm(this.reply);
  String reply;
  bool fail = false;
  int calls = 0;

  @override
  Future<String> complete({
    required String utterance,
    required AppLanguage language,
    required List<Map<String, String>> history,
  }) async {
    calls++;
    if (fail) throw Exception('network down');
    return reply;
  }
}

class Harness {
  Harness({LlmProvider? llm, DateTime? start}) : clock = FakeClock(start) {
    repo = Repository(store, clock.call);
    app = AssistantController(
      repo: repo,
      voice: voice,
      llm: llm,
      spiritual: SpiritualService.fromJson(
        File('assets/spiritual_content/content.json').readAsStringSync(),
      ),
    );
  }
  final FakeClock clock;
  final MemoryStore store = MemoryStore();
  final DemoVoiceProvider voice = DemoVoiceProvider();
  late final Repository repo;
  late final AssistantController app;

  Future<void> demo([AppLanguage language = AppLanguage.en]) => app.loadDemo(language: language);
}
