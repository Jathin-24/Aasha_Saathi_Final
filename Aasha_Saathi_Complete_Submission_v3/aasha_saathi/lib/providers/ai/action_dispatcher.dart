import 'package:aasha_saathi/core/util.dart';
import 'package:aasha_saathi/localization/strings.dart';
import 'package:aasha_saathi/models/app_settings.dart';
import 'package:aasha_saathi/models/models.dart';
import 'package:aasha_saathi/providers/ai/conversation_engine.dart';
import 'package:aasha_saathi/providers/ai/intent.dart';
import 'package:aasha_saathi/services/emergency_service.dart';
import 'package:aasha_saathi/services/medicine_service.dart';
import 'package:aasha_saathi/services/repository.dart';
import 'package:aasha_saathi/services/wellbeing_services.dart';

enum AppDestination { home, medicine, scam, emergency, guardian }

class AssistantReply {
  const AssistantReply(this.text, {this.goTo, this.scam, this.reading, this.tool});
  final String text;
  final AppDestination? goTo;
  final ScamEvent? scam;
  final SpiritualItem? reading;

  /// The validated tool that actually ran, if any.
  final AppTool? tool;
}

/// The only place where an understood intent can change data. Replies about
/// data are built from templates and stored records, never from model text.
class ActionDispatcher {
  ActionDispatcher({
    required this.repo,
    required this.medicines,
    required this.emergency,
    required this.scams,
    required this.moods,
    required this.summaries,
    required this.spiritual,
  });

  final Repository repo;
  final MedicineService medicines;
  final EmergencyService emergency;
  final ScamService scams;
  final MoodService moods;
  final SummaryService summaries;
  SpiritualService spiritual;

  /// Dose awaiting a spoken yes or no.
  String? _pendingDoseId;
  DateTime? _pendingSince;

  /// A "yes" only answers a question asked moments ago.
  static const answerWindow = Duration(minutes: 3);

  void clearPending() => _pendingDoseId = null;

  /// Lets a reminder be answered with a plain "yes".
  void expectDoseAnswer(String eventId) {
    _pendingDoseId = eventId;
    _pendingSince = repo.clock();
  }

  static final _wantsHelp = RegExp(
    r'^\W*(yes|yeah|ha|haa|haan|avunu|aunu)(?![a-z])|^\W*(हाँ|हां|అవును|హా)|\b(help chahiye|madad chahiye|sahayam kavali|please call|call (my|the|a) )|(मदद|సహాయం).{0,8}(चाहिए|కావాలి)|^\W*(కావాలి|चाहिए)\W*$',
    caseSensitive: false,
    unicode: true,
  );
  static final _refusal = RegExp(
    r"\b(no|not|don'?t|nahi|nahin|vaddu|ledu)\b|नहीं|మत|వద్దు|లేదు|కాదు",
    caseSensitive: false,
    unicode: true,
  );

  Strings get _s => Strings(repo.profile.language);
  String get _address => _s.address(repo.profile.greetingStyle, repo.profile.name);

  AssistantReply _say(
    String key, {
    Map<String, String> p = const {},
    AppDestination? goTo,
    AppTool? tool,
  }) => AssistantReply(_s(key, {'address': _address, ...p}), goTo: goTo, tool: tool);

  String _dose(MedicineEvent e) =>
      '${e.medicineName} – ${clockText(e.scheduledAt)} (${_s('status_${e.status.name}')})';

  AssistantReply dispatch(Understanding u) {
    final p = u.parsed;
    final fresh = _pendingSince != null && repo.clock().difference(_pendingSince!) <= answerWindow;
    final pending = fresh ? _pendingDoseId : null;
    _pendingDoseId = null;

    final active = emergency.active;
    if (active != null && (p.intent == Intent.affirm || p.intent == Intent.deny)) {
      if (p.intent == Intent.deny) {
        emergency.cancel();
        return _say('reply_emergency_cancelled');
      }
      emergency.confirm();
      return _say('reply_emergency_countdown', goTo: AppDestination.emergency);
    }

    if (active != null) {
      final clearYes =
          (p.intent == Intent.unknown ||
              p.intent == Intent.contacts ||
              (p.intent == Intent.emergency && p.entities['concern'] == 'concern_help')) &&
          _wantsHelp.hasMatch(u.utterance) &&
          !_refusal.hasMatch(u.utterance);
      if (clearYes) {
        emergency.confirm();
        return _say('reply_emergency_countdown', goTo: AppDestination.emergency);
      }
      // A further symptom must never reopen the question during a countdown,
      // where answering "no" would cancel the alert.
      if (p.intent == Intent.emergency && active.status == EmergencyStatus.countdown) {
        return _say('reply_emergency_countdown', goTo: AppDestination.emergency);
      }
    }

    switch (p.intent) {
      case Intent.affirm:
        return pending == null ? _say('reply_chat') : _confirm(eventId: pending);
      case Intent.deny:
        return _say(pending == null ? 'reply_chat' : 'reply_med_not_taken');
      case Intent.emergency:
        final concern = p.entities['concern'] ?? '';
        emergency.raise(concern.startsWith('concern_') ? concern : 'concern_help');
        return _say(
          switch (concern) {
            'concern_distress' => 'reply_distress',
            'concern_overdose' => 'reply_overdose',
            _ => 'reply_emergency_ask',
          },
          goTo: AppDestination.emergency,
          tool: AppTool.createEmergencyEvent,
        );
      case Intent.checkScam:
        return checkMessage(p.entities['message'] ?? '');
      case Intent.confirmMedicine:
        // A cloud model alone can never record a dose: ask the elder.
        final local = u.deterministic;
        if (p.requiresConfirmation ||
            (p.fromCloud &&
                (local?.intent != Intent.confirmMedicine || local!.requiresConfirmation))) {
          return _askBeforeConfirm(_typeOf(p));
        }
        return _confirm(type: _typeOf(p));
      case Intent.askMedicineTaken:
      case Intent.medicineSchedule:
        final list = medicines.today();
        return list.isEmpty
            ? _say('reply_schedule_empty', tool: AppTool.getMedicineSchedule)
            : _say(
                'reply_schedule',
                p: {'list': list.map(_dose).join('; ')},
                tool: AppTool.getMedicineSchedule,
              );
      case Intent.missedMedicines:
        final list = medicines.missedOrUnconfirmed();
        return list.isEmpty
            ? _say('reply_missed_none', tool: AppTool.getMissedMedicines)
            : _say(
                'reply_missed',
                p: {'list': list.map(_dose).join('; ')},
                tool: AppTool.getMissedMedicines,
              );
      case Intent.medicineNotTaken:
        return _say('reply_med_not_taken');
      case Intent.doseAdvice:
        return _say('reply_dose_advice');
      case Intent.mood:
        return _mood(p);
      case Intent.spiritual:
        return _reading(p.entities['kind'] ?? 'preferred');
      case Intent.contacts:
        return repo.guardians.isEmpty
            ? _say('reply_contacts_none', tool: AppTool.getGuardianContacts)
            : _say(
                'reply_contacts',
                p: {'list': repo.guardians.map((g) => '${g.name} ${g.phone}').join('; ')},
                tool: AppTool.getGuardianContacts,
              );
      case Intent.dailySummary:
        return AssistantReply(summaryText(summaries.create()), tool: AppTool.createDailySummary);
      case Intent.greet:
        return AssistantReply(
          _s.greeting(repo.profile.greetingStyle, repo.profile.name, repo.clock()),
        );
      case Intent.thanks:
        return _say('reply_thanks');
      case Intent.chat:
        return p.response != null ? AssistantReply(p.response!) : _say('reply_chat');
      case Intent.unknown:
        return p.response != null ? AssistantReply(p.response!) : _say('reply_unknown');
    }
  }

  MedicineType? _typeOf(ParsedIntent p) =>
      MedicineType.values.where((t) => t.name == p.entities['type']).firstOrNull;

  AssistantReply _askBeforeConfirm(MedicineType? type) {
    final open = medicines.confirmable().where((e) => type == null || e.type == type).toList();
    if (open.length != 1) {
      return open.isEmpty
          ? _say('reply_med_nothing')
          : _say(
              'reply_med_choose',
              p: {'choices': open.map((e) => e.medicineName).join(', ')},
              goTo: AppDestination.medicine,
            );
    }
    expectDoseAnswer(open.single.id);
    return _say('reply_med_check', p: {'medicine': open.single.medicineName});
  }

  AssistantReply confirmDose(String eventId) => _confirm(eventId: eventId);

  AssistantReply _confirm({String? eventId, MedicineType? type}) {
    final r = medicines.confirm(eventId: eventId, type: type);
    const tool = AppTool.confirmMedicineTaken;
    switch (r.outcome) {
      case ConfirmOutcome.confirmed:
        return _say(
          'reply_med_taken',
          p: {'medicine': r.event!.medicineName, 'time': clockText(r.event!.takenAt!)},
          tool: tool,
        );
      case ConfirmOutcome.alreadyTaken:
        return _say(
          'reply_med_already',
          p: {'medicine': r.event!.medicineName, 'time': clockText(r.event!.takenAt!)},
        );
      case ConfirmOutcome.needsChoice:
        return _say(
          'reply_med_choose',
          p: {
            'choices': r.choices
                .map((e) => '${e.medicineName} (${clockText(e.scheduledAt)})')
                .join(', '),
          },
          goTo: AppDestination.medicine,
        );
      case ConfirmOutcome.nothingDue:
      case ConfirmOutcome.notFound:
        return _say('reply_med_nothing');
    }
  }

  AssistantReply checkMessage(String message) {
    // A bare "check this message" has nothing to analyse yet.
    final bare = message.length < 40 && scams.detector.analyze(message).risk != ScamRisk.suspicious;
    if (bare) return _say('reply_scam_paste', goTo: AppDestination.scam);
    final event = scams.check(message);
    return AssistantReply(
      _s('reply_scam_${event.risk.name}'),
      goTo: AppDestination.scam,
      scam: event,
      tool: AppTool.checkSuspiciousMessage,
    );
  }

  AssistantReply _mood(ParsedIntent p) {
    final mood = Mood.values.where((m) => m.name == p.entities['mood']).firstOrNull;
    if (mood == null) {
      return p.response != null ? AssistantReply(p.response!) : _say('reply_chat');
    }
    moods.record(mood);
    final key = switch (mood) {
      Mood.good => 'reply_mood_good',
      Mood.low => repo.settings.devotionalEnabled ? 'reply_mood_low_devotional' : 'reply_mood_low',
      Mood.unwell => 'reply_mood_unwell',
    };
    // Safety wording for "unwell" is fixed; kinder cloud text is fine otherwise.
    if (mood != Mood.unwell && p.response != null) {
      return AssistantReply(p.response!, tool: AppTool.createMoodEvent);
    }
    return _say(key, tool: AppTool.createMoodEvent);
  }

  AssistantReply _reading(String requested) {
    if (!repo.settings.devotionalEnabled) return _say('reply_devotional_off');
    final kind = switch (requested) {
      'hanuman' || 'gita' || 'peaceful' => requested,
      _ => switch (repo.settings.spiritualPreference) {
        SpiritualPreference.hanumanChalisa => 'hanuman',
        SpiritualPreference.gita => 'gita',
        SpiritualPreference.peaceful => 'peaceful',
      },
    };
    final item = spiritual.retrieve(kind);
    if (item == null) return _say('reply_content_missing');
    repo.log(ActivityType.conversation, 'act_spiritual');
    final lang = repo.profile.language.name;
    return AssistantReply(
      [
        item.title[lang] ?? '',
        item.text,
        item.meaning[lang] ?? '',
      ].where((s) => s.isNotEmpty).join('\n\n'),
      reading: item,
      tool: AppTool.retrieveSpiritualContent,
    );
  }

  String summaryText(DailySummary d) => _s('reply_summary', {
    'taken': '${d.taken}',
    'pending': '${d.pending}',
    'unconfirmed': '${d.unconfirmed}',
    'missed': '${d.missed}',
    'scamChecks': '${d.scamChecks}',
    'suspicious': '${d.suspiciousMessages}',
    'emergencies': '${d.emergencyEvents}',
    'interactions': '${d.interactions}',
    'mood': d.moods.isEmpty || !repo.settings.shareMoodWithGuardian
        ? _s('mood_none')
        : d.moods.map((m) => _s('mood_${m.name}')).join(', '),
  });
}
