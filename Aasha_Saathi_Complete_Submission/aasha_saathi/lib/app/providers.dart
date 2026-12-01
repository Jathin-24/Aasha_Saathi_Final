import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/ai/conversation_engine.dart';
import '../providers/ai/llm_provider.dart';
import '../providers/voice/demo_voice_provider.dart';
import '../providers/voice/device_voice_provider.dart';
import '../providers/voice/fallback_voice_provider.dart';
import '../providers/voice/voice_provider.dart';
import '../services/core_services.dart';
import '../services/reminder_service.dart';

const backendUrl = String.fromEnvironment('BACKEND_URL'); // empty => fully offline/demo

final servicesProvider = Provider<AppServices>((ref) => throw UnimplementedError('override in main'));
final voiceProvider = Provider<VoiceProvider>((ref) => FallbackVoiceProvider([DeviceVoiceProvider(), DemoVoiceProvider()]));
final assistantProvider = ChangeNotifierProvider<AssistantController>((ref) {
  final s = ref.read(servicesProvider);
  final llm = backendUrl.isEmpty ? null : BackendLlmProvider(backendUrl);
  return AssistantController(s, ConversationEngine(s, llm: llm), ref.read(voiceProvider));
});

/// One pipeline for real speech, typed text and Demo Mode.
class AssistantController extends ChangeNotifier {
  final AppServices services; final ConversationEngine engine; final VoiceProvider voice;
  AssistantController(this.services, this.engine, this.voice);
  String transcript = '', response = '', status = '';
  bool listening = false, speaking = false;
  String? pendingEmergencyKind;
  String get lang => services.profile().language;

  Timer? _timer;
  late final ReminderService _reminders = ReminderService(services);
  void startReminders() {
    _timer ??= Timer.periodic(const Duration(seconds: 30), (_) async {
      for (final t in await _reminders.tick()) { await say(t); }
      notifyListeners();
    });
  }
  @override
  void dispose() { _timer?.cancel(); super.dispose(); }

  void refresh() => notifyListeners();

  Future<void> listen() async {
    if (listening) return;
    listening = true; status = ''; notifyListeners();
    final r = await voice.listen(lang: lang, onPartial: (p) { transcript = p; notifyListeners(); });
    listening = false;
    if (r.ok) { await process(r.transcript); return; }
    status = switch (r.error) {
      VoiceError.permissionDenied => 'Microphone not allowed. You can type instead.',
      VoiceError.unsupportedLanguage => 'This device cannot recognise that language. You can type instead.',
      VoiceError.noSpeech => 'I did not hear anything. Please try again.',
      _ => 'Voice is not available now. You can type instead.',
    };
    notifyListeners();
  }

  Future<void> process(String text) async {
    transcript = text; notifyListeners();
    final r = await engine.handle(text, lang);
    response = r.text;
    if (r.emergencyPrompt) pendingEmergencyKind = r.emergencyKind;
    notifyListeners();
    speaking = true; notifyListeners();
    try { await voice.speak(response, lang: lang, rate: services.profile().voiceSpeed); } catch (_) {/* text already visible */}
    speaking = false; notifyListeners();
  }

  Future<void> say(String text) async { response = text; notifyListeners(); try { await voice.speak(text, lang: lang); } catch (_) {} }
}
