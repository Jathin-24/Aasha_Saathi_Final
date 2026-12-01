import 'voice_provider.dart';

/// Tries providers in priority order; on error moves to the next.
/// Permission denial and "no speech" are user-level outcomes and are returned as-is.
class FallbackVoiceProvider implements VoiceProvider {
  final List<VoiceProvider> chain;
  String active = 'none';
  FallbackVoiceProvider(this.chain);

  @override
  String get name => 'chain($active)';
  @override
  Future<bool> isAvailable() async { for (final p in chain) { if (await p.isAvailable()) return true; } return false; }

  @override
  Future<SttResult> listen({required String lang, void Function(String partial)? onPartial}) async {
    SttResult last = const SttResult(error: VoiceError.unavailable);
    for (final p in chain) {
      if (!await p.isAvailable()) continue;
      active = p.name;
      last = await p.listen(lang: lang, onPartial: onPartial);
      if (last.ok || last.error == VoiceError.permissionDenied || last.error == VoiceError.noSpeech) return last;
    }
    return last;
  }

  @override
  Future<void> speak(String text, {required String lang, double rate = 0.45}) async {
    for (final p in chain) {
      try {
        if (await p.isAvailable()) { await p.speak(text, lang: lang, rate: rate); return; }
      } catch (_) {/* try next */}
    }
  }
  @override
  Future<void> stop() async { for (final p in chain) { await p.stop(); } }
}
