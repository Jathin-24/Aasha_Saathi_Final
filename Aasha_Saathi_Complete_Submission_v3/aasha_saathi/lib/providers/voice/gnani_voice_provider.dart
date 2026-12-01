import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:aasha_saathi/core/config.dart';
import 'package:aasha_saathi/models/models.dart';
import 'package:aasha_saathi/providers/voice/voice_provider.dart';
import 'package:aasha_saathi/providers/voice/wav.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:http/http.dart' as http;
import 'package:record/record.dart';

/// Gnani (Vachana) speech through the project backend, which adds the API key.
/// Push to talk: audio is recorded only between the two taps (15 s maximum).
class GnaniVoiceProvider implements VoiceProvider {
  GnaniVoiceProvider([http.Client? client]) : _client = client ?? http.Client();

  static const sampleRate = 16000;
  static const maxRecording = Duration(seconds: 15);
  static const _timeout = Duration(seconds: 20);

  final http.Client _client;
  AudioRecorder? _recorder;
  AudioPlayer? _player;
  StreamSubscription<Uint8List>? _subscription;
  final BytesBuilder _pcm = BytesBuilder(copy: true);
  Timer? _limit;
  Completer<void>? _playing;
  void Function(SpeechResult)? _onResult;
  void Function(VoiceException)? _onError;
  AppLanguage _language = AppLanguage.te;

  @override
  String get statusKey => 'statusGnani';

  @override
  Future<void> startListening({
    required AppLanguage language,
    required void Function(SpeechResult) onResult,
    required void Function(VoiceException) onError,
  }) async {
    _onResult = onResult;
    _onError = onError;
    _language = language;
    final recorder = _recorder ??= AudioRecorder();
    if (!await recorder.hasPermission()) {
      throw VoiceException(VoiceError.permissionDenied);
    }
    _pcm.clear();
    final stream = await recorder.startStream(
      const RecordConfig(encoder: AudioEncoder.pcm16bits, sampleRate: sampleRate, numChannels: 1),
    );
    _subscription = stream.listen(_pcm.add);
    _limit = Timer(maxRecording, stopListening);
  }

  Future<void> _stopRecorder() async {
    _limit?.cancel();
    _limit = null;
    await _recorder?.stop();
    await _subscription?.cancel();
    _subscription = null;
  }

  @override
  Future<void> stopListening() async {
    if (_subscription == null) return;
    try {
      await _stopRecorder();
      final audio = _pcm.takeBytes();
      if (audio.isEmpty) throw VoiceException(VoiceError.noSpeech);
      final request = http.MultipartRequest('POST', AppConfig.endpoint('/v1/voice/stt'))
        ..headers.addAll(AppConfig.headers)
        ..fields['language_code'] = _language.localeTag
        ..files.add(
          http.MultipartFile.fromBytes(
            'audio_file',
            wavFromPcm16(audio, sampleRate),
            filename: 'speech.wav',
          ),
        );
      final response = await http.Response.fromStream(
        await _client.send(request).timeout(_timeout),
      );
      if (response.statusCode != 200) {
        throw VoiceException(VoiceError.network, 'STT ${response.statusCode}');
      }
      final body = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      _onResult?.call(
        SpeechResult(
          (body['transcript'] as String?) ?? '',
          detectedLanguage: body['detected_language_code'] as String?,
        ),
      );
    } on VoiceException catch (e) {
      _onError?.call(e);
    } catch (e) {
      _onError?.call(VoiceException(VoiceError.network, '$e'));
    }
  }

  @override
  Future<void> cancelListening() async {
    await _stopRecorder();
    _pcm.clear();
  }

  @override
  Future<void> speak(String text, SpeechOptions options) async {
    final response = await _client
        .post(
          AppConfig.endpoint('/v1/voice/tts'),
          headers: {...AppConfig.headers, 'Content-Type': 'application/json'},
          body: jsonEncode({
            'text': text,
            'language': options.language.localeTag,
            'speed': options.rate.clamp(0.85, 1.15),
          }),
        )
        .timeout(_timeout);
    if (response.statusCode != 200) {
      throw VoiceException(VoiceError.network, 'TTS ${response.statusCode}');
    }
    final player = _player ??= AudioPlayer();
    await stopSpeaking();
    final done = _playing = Completer<void>();
    final sub = player.onPlayerComplete.listen((_) {
      if (!done.isCompleted) done.complete();
    });
    try {
      await player.setVolume(options.volume);
      await player.play(BytesSource(response.bodyBytes, mimeType: 'audio/wav'));
      await done.future.timeout(const Duration(minutes: 2), onTimeout: () {});
    } finally {
      await sub.cancel();
    }
  }

  @override
  Future<void> stopSpeaking() async {
    await _player?.stop();
    final playing = _playing;
    if (playing != null && !playing.isCompleted) playing.complete();
  }
}
