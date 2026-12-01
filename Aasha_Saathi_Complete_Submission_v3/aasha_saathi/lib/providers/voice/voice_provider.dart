import 'package:aasha_saathi/models/models.dart';

enum VoiceError { permissionDenied, unavailable, unsupportedLanguage, noSpeech, network, failed }

class VoiceException implements Exception {
  VoiceException(this.error, [this.detail = '']);
  final VoiceError error;
  final String detail;
  @override
  String toString() => 'VoiceException($error) $detail';
}

class SpeechResult {
  const SpeechResult(
    this.transcript, {
    this.detectedLanguage,
    this.confidence,
    this.isFinal = true,
  });
  final String transcript;
  final String? detectedLanguage;

  /// Only set when the engine really reports one. Never invented.
  final double? confidence;
  final bool isFinal;
}

class SpeechOptions {
  const SpeechOptions({
    required this.language,
    this.rate = 0.9,
    this.volume = 1.0,
    this.voice = '',
  });
  final AppLanguage language;
  final double rate, volume;
  final String voice;
}

abstract class VoiceProvider {
  String get statusKey;

  /// Starts one user-initiated listening session. [onResult] may fire with
  /// partial results; the session ends after a final result or [onError].
  Future<void> startListening({
    required AppLanguage language,
    required void Function(SpeechResult) onResult,
    required void Function(VoiceException) onError,
  });

  Future<void> stopListening();
  Future<void> cancelListening();
  Future<void> speak(String text, SpeechOptions options);
  Future<void> stopSpeaking();
}

/// Works with no microphone and no network. Tests can queue transcripts.
class DemoVoiceProvider implements VoiceProvider {
  final List<String> scripted = [];
  final List<String> spoken = [];

  @override
  String get statusKey => 'statusDemo';

  @override
  Future<void> startListening({
    required AppLanguage language,
    required void Function(SpeechResult) onResult,
    required void Function(VoiceException) onError,
  }) async {
    if (scripted.isEmpty) {
      onError(VoiceException(VoiceError.unavailable));
    } else {
      onResult(SpeechResult(scripted.removeAt(0)));
    }
  }

  @override
  Future<void> stopListening() async {}
  @override
  Future<void> cancelListening() async {}
  @override
  Future<void> speak(String text, SpeechOptions options) async => spoken.add(text);
  @override
  Future<void> stopSpeaking() async {}
}
