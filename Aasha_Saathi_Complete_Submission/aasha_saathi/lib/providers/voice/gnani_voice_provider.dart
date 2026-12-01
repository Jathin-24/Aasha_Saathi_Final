import 'voice_provider.dart';

/// Gnani AI via OUR backend proxy (keys never ship in the app).
/// STATUS: adapter shell only. Official Gnani request formats and audio capture
/// (needs a recording plugin) are NOT implemented here; see docs/API_INTEGRATION.md.
/// Without [proxyBaseUrl] it reports notConfigured so the chain falls back to device voice.
class GnaniVoiceProvider implements VoiceProvider {
  final String? proxyBaseUrl;
  GnaniVoiceProvider({this.proxyBaseUrl});

  @override
  String get name => 'gnani';
  @override
  Future<bool> isAvailable() async => false; // flips true only once capture + proxy are implemented and verified
  @override
  Future<SttResult> listen({required String lang, void Function(String partial)? onPartial}) async =>
      const SttResult(error: VoiceError.notConfigured);
  @override
  Future<void> speak(String text, {required String lang, double rate = 0.45}) async =>
      throw UnsupportedError('Gnani TTS not implemented');
  @override
  Future<void> stop() async {}
}
