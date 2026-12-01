import 'dart:async';

import 'package:aasha_saathi/core/util.dart';
import 'package:aasha_saathi/localization/strings.dart';
import 'package:aasha_saathi/models/models.dart';
import 'package:aasha_saathi/providers/ai/action_dispatcher.dart';
import 'package:aasha_saathi/providers/ai/conversation_engine.dart';
import 'package:aasha_saathi/providers/ai/llm.dart';
import 'package:aasha_saathi/providers/voice/voice_provider.dart';
import 'package:aasha_saathi/services/demo_data.dart';
import 'package:aasha_saathi/services/emergency_service.dart';
import 'package:aasha_saathi/services/medicine_service.dart';
import 'package:aasha_saathi/services/repository.dart';
import 'package:aasha_saathi/services/wellbeing_services.dart';

enum AssistantPhase { idle, listening, thinking, speaking }

enum DemoStep {
  greeting,
  reminder,
  confirm,
  missed,
  lonely,
  chalisa,
  gita,
  otp,
  kyc,
  chest,
  dizzy,
  summary,
  reset,
}

/// The single application pipeline. Voice, typed text, buttons and the demo
/// panel all go through here. Pure Dart so it can be tested without Flutter.
class AssistantController {
  AssistantController({
    required this.repo,
    required this.voice,
    VoiceProvider? fallbackVoice,
    LlmProvider? llm,
    SpiritualService? spiritual,
  }) : fallbackVoice = fallbackVoice ?? voice,
       engine = ConversationEngine(llm: llm),
       medicines = MedicineService(repo),
       emergency = EmergencyService(repo),
       scams = ScamService(repo),
       moods = MoodService(repo),
       summaries = SummaryService(repo) {
    dispatcher = ActionDispatcher(
      repo: repo,
      medicines: medicines,
      emergency: emergency,
      scams: scams,
      moods: moods,
      summaries: summaries,
      spiritual: spiritual ?? SpiritualService(const []),
    );
  }

  final Repository repo;

  /// Preferred voice engine (may be Gnani).
  VoiceProvider voice;

  /// Device engine used when the preferred one fails.
  final VoiceProvider fallbackVoice;

  /// Gnani engine, used only when enabled outside Demo Mode.
  VoiceProvider? cloudVoice;

  final ConversationEngine engine;
  final MedicineService medicines;
  final EmergencyService emergency;
  final ScamService scams;
  final MoodService moods;
  final SummaryService summaries;
  late final ActionDispatcher dispatcher;

  AssistantPhase phase = AssistantPhase.idle;
  String heard = '';
  String reply = '';
  ScamEvent? lastScam;

  /// Localization key of the current problem, if any.
  String? noticeKey;

  /// Set when the UI should move to another destination.
  AppDestination? requestedDestination;

  void Function() onChanged = () {};
  VoiceProvider? _listeningWith;
  bool _cloudVoiceFailed = false;
  int _speechToken = 0;
  int _listenToken = 0;
  int? _lastMealHour;
  String? _lastCheckInDay;
  String? _lastSummaryDay;

  Strings get strings => Strings(repo.profile.language);
  bool get cloudAllowed => !repo.settings.demoMode;
  bool get useCloudAi => cloudAllowed && repo.settings.useCloudAi && engine.llm != null;
  bool get useCloudVoice =>
      cloudAllowed && repo.settings.preferGnaniVoice && cloudVoice != null && !_cloudVoiceFailed;

  VoiceProvider get activeVoice => useCloudVoice ? cloudVoice! : voice;

  void _changed() => onChanged();

  Future<void> persist() async {
    await repo.save();
    if (repo.storageError) noticeKey = 'errStorage';
    _changed();
  }

  // ---- Voice ---------------------------------------------------------------

  /// Tap once to listen, tap again to stop. Never records on its own.
  /// With [onTranscript] the words are returned instead of being acted on.
  Future<void> toggleListening({void Function(String)? onTranscript}) async {
    if (phase == AssistantPhase.listening) {
      await _listeningWith?.stopListening();
      return;
    }
    await stopSpeaking();
    final provider = activeVoice;
    _listeningWith = provider;
    final token = ++_listenToken;
    phase = AssistantPhase.listening;
    noticeKey = null;
    heard = '';
    _changed();
    var finished = false;

    void fail(VoiceException e) {
      if (finished || token != _listenToken) return;
      finished = true;
      if (identical(provider, cloudVoice)) _cloudVoiceFailed = true;
      phase = AssistantPhase.idle;
      noticeKey = switch (e.error) {
        VoiceError.permissionDenied => 'errMic',
        VoiceError.unsupportedLanguage => 'errLanguage',
        VoiceError.network => 'errNetwork',
        VoiceError.unavailable => 'errMic',
        VoiceError.noSpeech || VoiceError.failed => 'errSpeech',
      };
      _changed();
    }

    try {
      await provider.startListening(
        language: repo.profile.language,
        onError: fail,
        onResult: (r) {
          if (finished || token != _listenToken) return;
          heard = r.transcript;
          if (!r.isFinal) {
            _changed();
            return;
          }
          finished = true;
          phase = AssistantPhase.idle;
          if (r.transcript.trim().isEmpty) {
            noticeKey = 'errSpeech';
            _changed();
          } else if (onTranscript != null) {
            onTranscript(r.transcript);
            _changed();
          } else {
            unawaited(handleUtterance(r.transcript));
          }
        },
      );
    } on VoiceException catch (e) {
      fail(e);
    } catch (e) {
      fail(VoiceException(VoiceError.failed, '$e'));
    }
  }

  Future<void> cancelListening() async {
    _listenToken++;
    await _listeningWith?.cancelListening();
    if (phase == AssistantPhase.listening) phase = AssistantPhase.idle;
    _changed();
  }

  Future<void> speak(String text) async {
    if (!repo.settings.speakReplies || text.isEmpty) return;
    final token = ++_speechToken;
    final options = SpeechOptions(
      language: repo.profile.language,
      rate: repo.settings.voiceSpeed,
      volume: repo.settings.voiceVolume,
      voice: repo.settings.assistantVoice,
    );
    phase = AssistantPhase.speaking;
    _changed();
    final provider = activeVoice;
    try {
      await provider.speak(text, options);
    } catch (_) {
      var recovered = false;
      if (!identical(provider, fallbackVoice)) {
        if (identical(provider, cloudVoice)) _cloudVoiceFailed = true;
        try {
          await fallbackVoice.speak(text, options);
          recovered = true;
        } catch (_) {}
      }
      // The reply stays on screen as large text either way.
      if (!recovered) noticeKey = 'errLanguage';
    }
    if (token == _speechToken && phase == AssistantPhase.speaking) phase = AssistantPhase.idle;
    _changed();
  }

  Future<void> stopSpeaking() async {
    _speechToken++;
    try {
      await activeVoice.stopSpeaking();
    } catch (_) {}
    if (phase == AssistantPhase.speaking) phase = AssistantPhase.idle;
  }

  // ---- Conversation --------------------------------------------------------

  Future<AssistantReply> handleUtterance(String utterance) async {
    final text = utterance.trim();
    heard = text;
    noticeKey = null;
    if (text.isEmpty) {
      final r = AssistantReply(strings('reply_empty'));
      await _deliver(r);
      return r;
    }
    phase = AssistantPhase.thinking;
    _changed();
    final understanding = await engine.understand(
      text,
      repo.profile.language,
      useCloud: useCloudAi,
    );
    if (understanding.cloudFailed) noticeKey = 'aiFallback';
    final r = dispatcher.dispatch(understanding);
    engine.context
      ..add(true, text)
      ..add(false, r.text);
    repo.log(ActivityType.conversation, 'act_conversation');
    _remember(true, text);
    await _deliver(r);
    return r;
  }

  void _remember(bool fromElder, String text) {
    if (!repo.settings.storeConversation) return;
    final now = repo.clock();
    repo.messages.add(
      ConversationMessage(id: newId('msg', now), fromElder: fromElder, text: text, at: now),
    );
  }

  Future<void> _deliver(AssistantReply r, {bool navigate = true}) async {
    reply = r.text;
    if (r.scam != null) lastScam = r.scam;
    if (navigate && r.goTo != null) requestedDestination = r.goTo;
    phase = AssistantPhase.idle;
    _remember(false, r.text);
    await persist();
    unawaited(speak(r.text));
  }

  // ---- Buttons -------------------------------------------------------------

  Future<void> confirmDose(String eventId) {
    dispatcher.clearPending();
    return _deliver(dispatcher.confirmDose(eventId), navigate: false);
  }

  Future<ScamEvent?> checkMessage(String message) async {
    if (message.trim().isEmpty) return null;
    dispatcher.clearPending();
    // Pasted text always gets a full analysis, however short.
    final event = scams.check(message);
    lastScam = event;
    await _deliver(
      AssistantReply(strings('reply_scam_${event.risk.name}'), scam: event),
      navigate: false,
    );
    return event;
  }

  Future<void> pressHelp() async {
    dispatcher.clearPending();
    emergency.raise('concern_button');
    await _deliver(AssistantReply(strings('reply_emergency_ask')), navigate: false);
  }

  Future<void> confirmEmergency() async {
    dispatcher.clearPending();
    if (emergency.confirm()) {
      await _deliver(AssistantReply(strings('reply_emergency_countdown')), navigate: false);
    }
  }

  Future<void> cancelEmergency() async {
    dispatcher.clearPending();
    if (emergency.cancel()) {
      await _deliver(AssistantReply(strings('reply_emergency_cancelled')), navigate: false);
    }
  }

  Future<void> createSummary() async {
    summaries.create();
    await persist();
  }

  // ---- Timers --------------------------------------------------------------

  /// Called about once a second by the app shell.
  Future<void> onTick() async {
    if (!repo.settings.onboarded) return;
    final changedEmergency = emergency.tick();
    if (changedEmergency != null) {
      dispatcher.clearPending();
      final key = changedEmergency.status == EmergencyStatus.alertSimulated
          ? 'reply_emergency_sent'
          : 'reply_emergency_unconfirmed';
      await _deliver(AssistantReply(strings(key), goTo: AppDestination.emergency));
      return; // The result must be heard before anything else is said.
    }
    if (emergency.active != null) {
      _changed(); // countdown display
      return; // Nothing may talk over an emergency question.
    }

    // Never talk over the elder while the microphone is open.
    if (phase == AssistantPhase.listening || phase == AssistantPhase.thinking) return;

    final before = repo.medicineEvents.length;
    final actions = medicines.tick();
    if (actions.isNotEmpty) {
      await _announce(actions);
    } else if (repo.medicineEvents.length != before) {
      await persist();
    }
    await _routinePrompts();
  }

  Future<void> _announce(List<ReminderAction> actions) async {
    dispatcher.clearPending();
    final due = actions
        .where((a) => a.kind == ReminderKind.first || a.kind == ReminderKind.repeat)
        .toList();
    if (due.isEmpty) {
      await persist();
      return;
    }
    final a = due.first;
    final names = due.map((d) => d.event.medicineName).join(', ');
    final address = strings.address(repo.profile.greetingStyle, repo.profile.name).trim();
    var text = strings(a.kind == ReminderKind.first ? 'reminder_first' : 'reminder_repeat', {
      'medicine': names,
      'address_c': address.isEmpty ? '' : '$address, ',
    });
    if (text.isNotEmpty) text = text[0].toUpperCase() + text.substring(1);
    // "Yes" is only accepted when exactly one dose was just asked about.
    if (due.length == 1) dispatcher.expectDoseAnswer(a.event.id);
    await _deliver(AssistantReply(text), navigate: false);
  }

  Future<void> _routinePrompts() async {
    final now = repo.clock();
    final s = repo.settings;
    final today = dayKey(now);
    if (s.dailySummaryEnabled && now.hour >= s.summaryHour && _lastSummaryDay != today) {
      _lastSummaryDay = today;
      await createSummary();
    }
    if (phase != AssistantPhase.idle || now.minute != 0) return;
    // Any new prompt replaces an unanswered dose question.
    final mealDue =
        s.mealRemindersEnabled && const [8, 13, 20].contains(now.hour) && _lastMealHour != now.hour;
    final moodDue = s.moodCheckInEnabled && now.hour == 10 && _lastCheckInDay != today;
    if (mealDue || moodDue) dispatcher.clearPending();
    if (s.mealRemindersEnabled &&
        const [8, 13, 20].contains(now.hour) &&
        _lastMealHour != now.hour) {
      _lastMealHour = now.hour;
      await _deliver(
        AssistantReply(
          strings('reminder_meal', {
            'address': strings.address(repo.profile.greetingStyle, repo.profile.name),
          }),
        ),
        navigate: false,
      );
    } else if (s.moodCheckInEnabled && now.hour == 10 && _lastCheckInDay != today) {
      _lastCheckInDay = today;
      await _deliver(
        AssistantReply(
          strings('reminder_mood', {
            'address': strings.address(repo.profile.greetingStyle, repo.profile.name),
          }),
        ),
        navigate: false,
      );
    }
  }

  // ---- Demo ----------------------------------------------------------------

  Future<void> loadDemo({AppLanguage? language}) async {
    final lang = language ?? repo.profile.language;
    await stopSpeaking();
    await repo.wipe();
    engine.context.clear();
    dispatcher.clearPending();
    heard = '';
    reply = '';
    lastScam = null;
    noticeKey = null;
    seedDemoData(repo, language: lang);
    medicines.ensureToday();
    await persist();
  }

  /// Sample speech for each language; the same words a person could say.
  static const demoUtterances = <DemoStep, Map<AppLanguage, String>>{
    DemoStep.greeting: {
      AppLanguage.en: 'Good morning Aasha',
      AppLanguage.hi: 'नमस्ते आशा',
      AppLanguage.te: 'శుభోదయం ఆశా',
    },
    DemoStep.confirm: {
      AppLanguage.en: 'I took my BP tablet',
      AppLanguage.hi: 'Aasha, maine BP ki dawai le li',
      AppLanguage.te: 'Aasha, naa BP tablet teesukunna',
    },
    DemoStep.lonely: {
      AppLanguage.en: 'I am feeling lonely',
      AppLanguage.hi: 'मुझे अकेलापन लग रहा है',
      AppLanguage.te: 'నాకు ఒంటరిగా అనిపిస్తోంది',
    },
    DemoStep.chalisa: {
      AppLanguage.en: 'Please read the Hanuman Chalisa',
      AppLanguage.hi: 'हनुमान चालीसा सुनाओ',
      AppLanguage.te: 'హనుమాన్ చాలీసా చదువు',
    },
    DemoStep.gita: {
      AppLanguage.en: 'Tell me a Gita verse',
      AppLanguage.hi: 'गीता का श्लोक सुनाओ',
      AppLanguage.te: 'భగవద్గీత శ్లోకం చెప్పు',
    },
    DemoStep.otp: {
      AppLanguage.en: 'Your bank account will be blocked. Share the OTP immediately to continue.',
      AppLanguage.hi: 'आपका खाता बंद हो जाएगा। तुरंत अपना OTP भेजें।',
      AppLanguage.te: 'మీ ఖాతా బ్లాక్ అవుతుంది. వెంటనే మీ OTP చెప్పండి.',
    },
    DemoStep.kyc: {
      AppLanguage.en: 'Dear customer, your KYC has expired. Update now at http://bit.ly/demo-kyc',
      AppLanguage.hi: 'आपका KYC समाप्त हो गया है। अभी अपडेट करें http://bit.ly/demo-kyc',
      AppLanguage.te: 'మీ KYC గడువు ముగిసింది. ఇప్పుడే అప్‌డేట్ చేయండి http://bit.ly/demo-kyc',
    },
    DemoStep.chest: {
      AppLanguage.en: 'I have chest pain',
      AppLanguage.hi: 'मेरे सीने में दर्द हो रहा है',
      AppLanguage.te: 'నాకు ఛాతీలో నొప్పిగా ఉంది',
    },
    DemoStep.dizzy: {
      AppLanguage.en: 'I am feeling very dizzy',
      AppLanguage.hi: 'Aasha, mujhe chakkar aa raha hai',
      AppLanguage.te: 'నాకు కళ్ళు తిరుగుతున్నాయి',
    },
    DemoStep.summary: {
      AppLanguage.en: 'Give me today\'s summary',
      AppLanguage.hi: 'आज का सारांश बताओ',
      AppLanguage.te: 'ఈ రోజు సారాంశం చెప్పు',
    },
  };

  /// Adds a clearly named demo dose when the scripted step needs an open one.
  MedicineEvent _demoDose(String idPrefix, String name, MedicineType type, Duration ago) {
    final now = repo.clock();
    var at = now.subtract(ago);
    if (dayKey(at) != dayKey(now)) at = DateTime(now.year, now.month, now.day);
    final id = newId(idPrefix, now);
    final event = MedicineEvent(
      id: id,
      medicineId: id,
      medicineName: name,
      type: type,
      scheduledAt: at,
    );
    repo.medicineEvents.add(event);
    return event;
  }

  Future<void> runDemo(DemoStep step) async {
    if (step == DemoStep.reset) {
      await loadDemo();
      return;
    }
    // A previous emergency demo must not swallow the next step.
    if (emergency.active != null) await cancelEmergency();
    medicines.ensureToday();

    switch (step) {
      case DemoStep.reminder:
        final event =
            medicines
                .confirmable()
                .where((e) => e.reminderCount == 0 && e.status == DoseStatus.pending)
                .firstOrNull ??
            _demoDose('demo', 'BP tablet (demo)', MedicineType.bp, Duration.zero);
        final action = medicines.advance(event, repo.clock());
        if (action != null) await _announce([action]);
        requestedDestination = AppDestination.home;
      case DemoStep.missed:
        final window = Duration(minutes: repo.settings.missedAfterMinutes);
        final event = _demoDose('demo-missed', 'Vitamin tablet (demo)', MedicineType.other, window);
        // Drive the real state machine forward with simulated times:
        // reminder, repeat, unconfirmed, then missed.
        final gap = Duration(minutes: repo.settings.repeatAfterMinutes);
        for (var i = 0; i < 3; i++) {
          medicines.advance(event, event.scheduledAt.add(gap * i));
        }
        medicines.advance(event, event.scheduledAt.add(window));
        requestedDestination = AppDestination.medicine;
      default:
        await handleUtterance(demoUtterances[step]![repo.profile.language]!);
        if (step == DemoStep.summary) requestedDestination = AppDestination.guardian;
    }
    await persist();
  }
}
