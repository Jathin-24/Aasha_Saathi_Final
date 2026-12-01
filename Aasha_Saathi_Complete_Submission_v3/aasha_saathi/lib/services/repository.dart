import 'dart:convert';

import 'package:aasha_saathi/core/util.dart';
import 'package:aasha_saathi/models/app_settings.dart';
import 'package:aasha_saathi/models/models.dart';
import 'package:aasha_saathi/services/key_value_store.dart';

/// All application data, held in memory and written through to [KeyValueStore].
/// A damaged collection is quarantined instead of crashing the app.
class Repository {
  Repository(this.store, this.clock) {
    load();
  }

  final KeyValueStore store;
  final Clock clock;

  late ElderProfile profile;
  late AppSettings settings;
  List<Guardian> guardians = [];
  List<Medicine> medicines = [];
  List<MedicineEvent> medicineEvents = [];
  List<MoodEvent> moods = [];
  List<ScamEvent> scams = [];
  List<EmergencyEvent> emergencies = [];
  List<ConversationMessage> messages = [];
  List<GuardianAlert> alerts = [];
  List<ActivityEntry> activity = [];
  List<DailySummary> summaries = [];

  /// Set when reading or writing failed; the UI shows a plain warning.
  bool storageError = false;

  Future<void> _queue = Future.value();

  void load() {
    profile =
        _readOne('profile', ElderProfile.fromJson) ??
        ElderProfile(id: 'elder', name: '', updatedAt: clock());
    settings = _readOne('settings', AppSettings.fromJson) ?? AppSettings();
    guardians = _readList('guardians', Guardian.fromJson);
    medicines = _readList('medicines', Medicine.fromJson);
    medicineEvents = _readList('medicineEvents', MedicineEvent.fromJson);
    moods = _readList('moods', MoodEvent.fromJson);
    scams = _readList('scams', ScamEvent.fromJson);
    emergencies = _readList('emergencies', EmergencyEvent.fromJson);
    messages = _readList('messages', ConversationMessage.fromJson);
    alerts = _readList('alerts', GuardianAlert.fromJson);
    activity = _readList('activity', ActivityEntry.fromJson);
    summaries = _readList('summaries', DailySummary.fromJson);
  }

  T? _readOne<T>(String key, T Function(Map<String, dynamic>) parse) {
    try {
      final raw = store.read(key);
      return raw == null ? null : parse(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      storageError = true;
      return null;
    }
  }

  List<T> _readList<T>(String key, T Function(Map<String, dynamic>) parse) {
    final String? raw;
    final result = <T>[];
    try {
      raw = store.read(key);
    } catch (_) {
      storageError = true;
      return result;
    }
    if (raw == null) return result;
    var damaged = false;
    try {
      for (final item in jsonDecode(raw) as List) {
        try {
          result.add(parse(item as Map<String, dynamic>));
        } catch (_) {
          damaged = true;
        }
      }
    } catch (_) {
      damaged = true;
    }
    if (damaged) {
      // Keep the original before any later save replaces it.
      storageError = true;
      store.write('$key.corrupt', raw).catchError((Object _) {});
    }
    return result;
  }

  /// Serialises writes so an older snapshot can never overwrite a newer one.
  Future<void> save() {
    prune();
    final snapshot = <String, Object?>{
      'profile': profile.toJson(),
      'settings': settings.toJson(),
      'guardians': guardians.map((e) => e.toJson()).toList(),
      'medicines': medicines.map((e) => e.toJson()).toList(),
      'medicineEvents': medicineEvents.map((e) => e.toJson()).toList(),
      'moods': moods.map((e) => e.toJson()).toList(),
      'scams': scams.map((e) => e.toJson()).toList(),
      'emergencies': emergencies.map((e) => e.toJson()).toList(),
      'messages': messages.map((e) => e.toJson()).toList(),
      'alerts': alerts.map((e) => e.toJson()).toList(),
      'activity': activity.map((e) => e.toJson()).toList(),
      'summaries': summaries.map((e) => e.toJson()).toList(),
    }.map((k, v) => MapEntry(k, jsonEncode(v)));

    return _queue = _queue.then((_) async {
      try {
        for (final e in snapshot.entries) {
          await store.write(e.key, e.value);
        }
      } catch (_) {
        storageError = true;
      }
    });
  }

  void prune() {
    final cutoff = clock().subtract(Duration(days: settings.retentionDays));
    medicineEvents.removeWhere((e) => e.scheduledAt.isBefore(cutoff));
    moods.removeWhere((e) => e.at.isBefore(cutoff));
    scams.removeWhere((e) => e.at.isBefore(cutoff));
    emergencies.removeWhere((e) => !e.isActive && e.createdAt.isBefore(cutoff));
    messages.removeWhere((e) => e.at.isBefore(cutoff));
    alerts.removeWhere((e) => e.at.isBefore(cutoff));
    activity.removeWhere((e) => e.at.isBefore(cutoff));
    summaries.removeWhere((e) => e.generatedAt.isBefore(cutoff));
    if (!settings.storeConversation) messages.clear();
    if (!settings.storeScamText) {
      for (var i = 0; i < scams.length; i++) {
        if (scams[i].excerpt.isNotEmpty) scams[i] = scams[i].withoutExcerpt();
      }
    }
  }

  void log(ActivityType type, String key, [Map<String, String> params = const {}]) {
    final now = clock();
    activity.add(
      ActivityEntry(id: newId('act', now), type: type, messageKey: key, params: params, at: now),
    );
  }

  /// Records a guardian alert if that category is enabled. Emergency alerts
  /// cannot be switched off. Nothing leaves the device.
  bool alertGuardian(AlertCategory category, String key, [Map<String, String> params = const {}]) {
    final enabled = switch (category) {
      AlertCategory.emergency => true,
      AlertCategory.medicine => settings.notifyMedicine,
      AlertCategory.scam => settings.notifyScam,
      AlertCategory.mood => settings.notifyMood && settings.shareMoodWithGuardian,
    };
    if (!enabled || guardians.isEmpty) return false;
    final now = clock();
    alerts.add(
      GuardianAlert(
        id: newId('alert', now),
        category: category,
        messageKey: key,
        params: params,
        at: now,
      ),
    );
    return true;
  }

  Future<void> wipe() async {
    await _queue;
    try {
      await store.clear();
    } catch (_) {
      storageError = true;
    }
    load();
  }
}
