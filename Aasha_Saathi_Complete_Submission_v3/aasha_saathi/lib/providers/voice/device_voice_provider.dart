import 'package:aasha_saathi/models/models.dart';
import 'package:aasha_saathi/providers/voice/voice_provider.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Speech engines built into the phone or browser. Language coverage depends
/// on the device; some browser engines send audio to the browser vendor.
class DeviceVoiceProvider implements VoiceProvider {
  final SpeechToText _stt = SpeechToText();
  final FlutterTts _tts = FlutterTts();

  bool _ready = false;
  void Function(VoiceException)? _onError;
  bool _gotFinal = false;
  String _partial = '';
  void Function(SpeechResult)? _onResult;

  @override
  String get statusKey => 'statusDevice';

  @override
  Future<void> startListening({
    required AppLanguage language,
    required void Function(SpeechResult) onResult,
    required void Function(VoiceException) onError,
  }) async {
    _onError = onError;
    _onResult = onResult;
    _gotFinal = false;
    _partial = '';
    try {
      // The first call asks the user for microphone permission.
      if (!_ready) {
        _ready = await _stt.initialize(onError: _handleError, onStatus: _handleStatus);
      }
      if (!_ready) {
        final allowed = await _stt.hasPermission;
        throw VoiceException(allowed ? VoiceError.unavailable : VoiceError.permissionDenied);
      }
      String? localeId;
      final wanted = language.localeTag.toLowerCase();
      final locales = await _stt.locales();
      for (final l in locales) {
        if (l.localeId.replaceAll('_', '-').toLowerCase() == wanted) localeId = l.localeId;
      }
      // Browsers often return no locale list; pass the tag and let them try.
      if (localeId == null && !kIsWeb && locales.isNotEmpty) {
        throw VoiceException(VoiceError.unsupportedLanguage, language.localeTag);
      }
      await _stt.listen(
        onResult: _handleResult,
        listenOptions: SpeechListenOptions(
          localeId: localeId ?? language.localeTag,
          listenFor: const Duration(seconds: 25),
          pauseFor: const Duration(seconds: 5),
          partialResults: true,
          cancelOnError: true,
        ),
      );
    } on VoiceException {
      rethrow;
    } catch (e) {
      throw VoiceException(VoiceError.failed, '$e');
    }
  }

  void _handleResult(SpeechRecognitionResult r) {
    _partial = r.recognizedWords;
    if (r.finalResult) _gotFinal = true;
    _onResult?.call(
      SpeechResult(
        r.recognizedWords,
        confidence: r.hasConfidenceRating && r.confidence > 0 ? r.confidence : null,
        isFinal: r.finalResult,
      ),
    );
  }

  /// Some engines stop without sending a final result.
  void _handleStatus(String status) {
    if (status != 'done') return;
    Future<void>.delayed(const Duration(milliseconds: 600), () {
      if (_gotFinal) return;
      _gotFinal = true;
      if (_partial.isEmpty) {
        _onError?.call(VoiceException(VoiceError.noSpeech));
      } else {
        _onResult?.call(SpeechResult(_partial));
      }
    });
  }

  void _handleError(SpeechRecognitionError e) {
    final m = e.errorMsg.toLowerCase();
    final error = m.contains('permission') || m.contains('not-allowed') || m.contains('not_allowed')
        ? VoiceError.permissionDenied
        : m.contains('network')
        ? VoiceError.network
        : m.contains('language')
        ? VoiceError.unsupportedLanguage
        : m.contains('no_match') || m.contains('no-speech') || m.contains('timeout')
        ? VoiceError.noSpeech
        : VoiceError.failed;
    _onError?.call(VoiceException(error, e.errorMsg));
  }

  @override
  Future<void> stopListening() => _stt.stop();

  @override
  Future<void> cancelListening() => _stt.cancel();

  @override
  Future<void> speak(String text, SpeechOptions options) async {
    final tag = options.language.localeTag;
    final available = await _tts.isLanguageAvailable(tag);
    if (available == false && !kIsWeb) {
      throw VoiceException(VoiceError.unsupportedLanguage, tag);
    }
    await _tts.awaitSpeakCompletion(true);
    await _tts.setLanguage(tag);
    if (options.voice.isNotEmpty) {
      final voices = (await _tts.getVoices) as List?;
      for (final v in voices ?? const []) {
        if (v is Map && v['name'] == options.voice) {
          await _tts.setVoice({'name': '${v['name']}', 'locale': '${v['locale']}'});
        }
      }
    }
    // On Android 0.5 is normal speed; in browsers 1.0 is normal.
    await _tts.setSpeechRate(kIsWeb ? options.rate : options.rate * 0.5);
    await _tts.setVolume(options.volume);
    await _tts.speak(text);
  }

  @override
  Future<void> stopSpeaking() async => _tts.stop();

  /// Names of installed voices for the language.
  Future<List<String>> voicesFor(AppLanguage language) async {
    try {
      final voices = (await _tts.getVoices) as List?;
      return [
        for (final v in voices ?? const [])
          if (v is Map && '${v['locale']}'.toLowerCase().startsWith(language.name)) '${v['name']}',
      ];
    } catch (_) {
      return const [];
    }
  }
}
