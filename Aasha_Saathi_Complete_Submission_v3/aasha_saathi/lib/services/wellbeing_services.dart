import 'dart:convert';

import 'package:aasha_saathi/core/util.dart';
import 'package:aasha_saathi/models/models.dart';
import 'package:aasha_saathi/services/repository.dart';
import 'package:aasha_saathi/services/scam_detector.dart';

class ScamService {
  ScamService(this.repo, [ScamDetector? detector]) : detector = detector ?? ScamDetector();
  final Repository repo;
  final ScamDetector detector;

  ScamEvent check(String message) {
    final result = detector.analyze(message);
    final notified =
        result.risk == ScamRisk.suspicious && repo.alertGuardian(AlertCategory.scam, 'alert_scam');
    final now = repo.clock();
    final event = ScamEvent(
      id: newId('scam', now),
      risk: result.risk,
      reasonKeys: result.reasonKeys,
      at: now,
      excerpt: repo.settings.storeScamText ? ScamDetector.redact(message) : '',
      guardianNotified: notified,
    );
    repo.scams.add(event);
    repo.log(ActivityType.scam, 'act_scam_${result.risk.name}');
    return event;
  }
}

class MoodService {
  MoodService(this.repo);
  final Repository repo;

  MoodEvent record(Mood mood) {
    final now = repo.clock();
    final shared = repo.settings.shareMoodWithGuardian;
    final event = MoodEvent(id: newId('mood', now), mood: mood, at: now, shared: shared);
    repo.moods.add(event);
    repo.log(ActivityType.mood, shared ? 'act_mood_${mood.name}' : 'act_mood_private');
    if (mood != Mood.good) repo.alertGuardian(AlertCategory.mood, 'alert_mood_${mood.name}');
    return event;
  }
}

class SpiritualItem {
  const SpiritualItem({
    required this.id,
    required this.kind,
    required this.title,
    required this.text,
    required this.meaning,
    required this.source,
  });
  final String id, kind, text, source;
  final Map<String, String> title, meaning;
}

class SpiritualService {
  SpiritualService(this.items);
  factory SpiritualService.fromJson(String raw) => SpiritualService([
    for (final j in (jsonDecode(raw) as Map<String, dynamic>)['items'] as List)
      SpiritualItem(
        id: j['id'] as String,
        kind: j['kind'] as String,
        title: Map<String, String>.from(j['title'] as Map),
        text: j['text'] as String? ?? '',
        meaning: Map<String, String>.from(j['meaning'] as Map),
        source: j['source'] as String,
      ),
  ]);

  final List<SpiritualItem> items;
  final Map<String, int> _next = {};

  /// Rotates through the items of a kind: hanuman, gita or peaceful.
  SpiritualItem? retrieve(String kind) {
    final matches = items.where((i) => i.kind == kind).toList();
    if (matches.isEmpty) return null;
    final i = _next[kind] ?? 0;
    _next[kind] = i + 1;
    return matches[i % matches.length];
  }
}

class SummaryService {
  SummaryService(this.repo);
  final Repository repo;

  /// Builds (and replaces) the summary for today from stored records only.
  DailySummary create() {
    final now = repo.clock();
    final today = dayKey(now);
    bool isToday(DateTime d) => dayKey(d) == today;
    final doses = repo.medicineEvents.where((e) => isToday(e.scheduledAt)).toList();
    int count(DoseStatus s) => doses.where((e) => e.status == s).length;
    final scams = repo.scams.where((e) => isToday(e.at)).toList();
    final summary = DailySummary(
      id: 'summary-$today',
      day: today,
      generatedAt: now,
      taken: count(DoseStatus.taken),
      pending: count(DoseStatus.pending),
      unconfirmed: count(DoseStatus.unconfirmed),
      missed: count(DoseStatus.missed),
      moods: repo.settings.shareMoodWithGuardian
          ? repo.moods.where((e) => e.shared && isToday(e.at)).map((e) => e.mood).toList()
          : const [],
      scamChecks: scams.length,
      suspiciousMessages: scams.where((s) => s.risk == ScamRisk.suspicious).length,
      emergencyEvents: repo.emergencies.where((e) => isToday(e.createdAt)).length,
      interactions: repo.activity
          .where((a) => isToday(a.at) && a.type == ActivityType.conversation)
          .length,
    );
    repo.summaries.removeWhere((s) => s.day == today);
    repo.summaries.add(summary);
    return summary;
  }
}
