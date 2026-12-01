import 'package:aasha_saathi/core/util.dart';

enum AppLanguage {
  te('te-IN', 'తెలుగు'),
  hi('hi-IN', 'हिन्दी'),
  en('en-IN', 'English');

  const AppLanguage(this.localeTag, this.nativeName);
  final String localeTag;
  final String nativeName;
}

/// How the assistant addresses the elder. Also selects grammatical gender.
enum GreetingStyle { amma, nanna, byName }

enum MedicineType { bp, diabetes, other }

/// pending: not resolved yet. unconfirmed: reminded and repeated, no answer.
/// missed: the confirmation window closed with no confirmation.
enum DoseStatus { pending, taken, unconfirmed, missed }

enum Mood { good, low, unwell }

enum ScamRisk { suspicious, needsVerification, safeLooking }

enum EmergencyStatus {
  awaitingConfirmation,
  countdown,
  alertSimulated,
  cancelled,
  unconfirmedConcern,
}

enum AlertCategory { medicine, scam, emergency, mood }

enum ActivityType { medicine, mood, scam, emergency, conversation, system }

DateTime _date(Object? v) => DateTime.parse(v! as String);
DateTime? _optDate(Object? v) => v == null ? null : DateTime.parse(v as String);

class ElderProfile {
  const ElderProfile({
    required this.id,
    required this.name,
    this.language = AppLanguage.te,
    this.greetingStyle = GreetingStyle.amma,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final AppLanguage language;
  final GreetingStyle greetingStyle;
  final DateTime updatedAt;

  ElderProfile copyWith({
    String? name,
    AppLanguage? language,
    GreetingStyle? greetingStyle,
    DateTime? updatedAt,
  }) => ElderProfile(
    id: id,
    name: name ?? this.name,
    language: language ?? this.language,
    greetingStyle: greetingStyle ?? this.greetingStyle,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'language': language.name,
    'greetingStyle': greetingStyle.name,
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory ElderProfile.fromJson(Map<String, dynamic> j) => ElderProfile(
    id: j['id'] as String,
    name: j['name'] as String,
    language: enumByName(AppLanguage.values, j['language'], AppLanguage.te),
    greetingStyle: enumByName(GreetingStyle.values, j['greetingStyle'], GreetingStyle.amma),
    updatedAt: _date(j['updatedAt']),
  );
}

class Guardian {
  const Guardian({
    required this.id,
    required this.name,
    required this.phone,
    this.relation = '',
    this.isEmergencyContact = false,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String phone;
  final String relation;
  final bool isEmergencyContact;
  final DateTime createdAt;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'phone': phone,
    'relation': relation,
    'isEmergencyContact': isEmergencyContact,
    'createdAt': createdAt.toIso8601String(),
  };

  factory Guardian.fromJson(Map<String, dynamic> j) => Guardian(
    id: j['id'] as String,
    name: j['name'] as String,
    phone: j['phone'] as String,
    relation: j['relation'] as String? ?? '',
    isEmergencyContact: j['isEmergencyContact'] as bool? ?? false,
    createdAt: _date(j['createdAt']),
  );
}

class Medicine {
  const Medicine({
    required this.id,
    required this.name,
    this.type = MedicineType.other,
    required this.hour,
    required this.minute,
    this.remind = true,
    this.active = true,
    required this.createdAt,
  });

  final String id;
  final String name;
  final MedicineType type;
  final int hour;
  final int minute;
  final bool remind;
  final bool active;

  /// Doses scheduled before this moment are never created, so adding a
  /// medicine in the evening does not show its morning dose as missed.
  final DateTime createdAt;

  Medicine copyWith({
    String? name,
    MedicineType? type,
    int? hour,
    int? minute,
    bool? remind,
    bool? active,
    DateTime? createdAt,
  }) => Medicine(
    id: id,
    name: name ?? this.name,
    type: type ?? this.type,
    hour: hour ?? this.hour,
    minute: minute ?? this.minute,
    remind: remind ?? this.remind,
    active: active ?? this.active,
    createdAt: createdAt ?? this.createdAt,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'type': type.name,
    'hour': hour,
    'minute': minute,
    'remind': remind,
    'active': active,
    'createdAt': createdAt.toIso8601String(),
  };

  factory Medicine.fromJson(Map<String, dynamic> j) => Medicine(
    id: j['id'] as String,
    name: j['name'] as String,
    type: enumByName(MedicineType.values, j['type'], MedicineType.other),
    hour: j['hour'] as int,
    minute: j['minute'] as int,
    remind: j['remind'] as bool? ?? true,
    active: j['active'] as bool? ?? true,
    createdAt: _date(j['createdAt']),
  );
}

/// One scheduled dose on one day.
class MedicineEvent {
  MedicineEvent({
    required this.id,
    required this.medicineId,
    required this.medicineName,
    required this.type,
    required this.scheduledAt,
    this.status = DoseStatus.pending,
    this.reminderCount = 0,
    this.lastRemindedAt,
    this.takenAt,
    this.guardianNotified = false,
  });

  final String id;
  final String medicineId;
  final String medicineName;
  final MedicineType type;
  final DateTime scheduledAt;
  DoseStatus status;
  int reminderCount;
  DateTime? lastRemindedAt;
  DateTime? takenAt;
  bool guardianNotified;

  Map<String, Object?> toJson() => {
    'id': id,
    'medicineId': medicineId,
    'medicineName': medicineName,
    'type': type.name,
    'scheduledAt': scheduledAt.toIso8601String(),
    'status': status.name,
    'reminderCount': reminderCount,
    'lastRemindedAt': lastRemindedAt?.toIso8601String(),
    'takenAt': takenAt?.toIso8601String(),
    'guardianNotified': guardianNotified,
  };

  factory MedicineEvent.fromJson(Map<String, dynamic> j) => MedicineEvent(
    id: j['id'] as String,
    medicineId: j['medicineId'] as String,
    medicineName: j['medicineName'] as String,
    type: enumByName(MedicineType.values, j['type'], MedicineType.other),
    scheduledAt: _date(j['scheduledAt']),
    status: enumByName(DoseStatus.values, j['status'], DoseStatus.pending),
    reminderCount: j['reminderCount'] as int? ?? 0,
    lastRemindedAt: _optDate(j['lastRemindedAt']),
    takenAt: _optDate(j['takenAt']),
    guardianNotified: j['guardianNotified'] as bool? ?? false,
  );
}

class MoodEvent {
  const MoodEvent({
    required this.id,
    required this.mood,
    required this.at,
    this.note = '',
    this.shared = true,
  });
  final String id;
  final Mood mood;
  final DateTime at;
  final String note;
  final bool shared;

  Map<String, Object?> toJson() => {
    'id': id,
    'mood': mood.name,
    'at': at.toIso8601String(),
    'note': note,
    'shared': shared,
  };

  factory MoodEvent.fromJson(Map<String, dynamic> j) => MoodEvent(
    id: j['id'] as String,
    mood: enumByName(Mood.values, j['mood'], Mood.low),
    at: _date(j['at']),
    note: j['note'] as String? ?? '',
    shared: j['shared'] as bool? ?? true,
  );
}

class ScamEvent {
  const ScamEvent({
    required this.id,
    required this.risk,
    required this.reasonKeys,
    required this.at,
    this.excerpt = '',
    this.guardianNotified = false,
  });
  final String id;
  final ScamRisk risk;
  final List<String> reasonKeys;
  final DateTime at;

  /// Redacted excerpt; empty when the privacy setting disables storage.
  final String excerpt;
  final bool guardianNotified;

  ScamEvent withoutExcerpt() => ScamEvent(
    id: id,
    risk: risk,
    reasonKeys: reasonKeys,
    at: at,
    guardianNotified: guardianNotified,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'risk': risk.name,
    'reasonKeys': reasonKeys,
    'at': at.toIso8601String(),
    'excerpt': excerpt,
    'guardianNotified': guardianNotified,
  };

  factory ScamEvent.fromJson(Map<String, dynamic> j) => ScamEvent(
    id: j['id'] as String,
    risk: enumByName(ScamRisk.values, j['risk'], ScamRisk.needsVerification),
    reasonKeys: (j['reasonKeys'] as List).cast<String>(),
    at: _date(j['at']),
    excerpt: j['excerpt'] as String? ?? '',
    guardianNotified: j['guardianNotified'] as bool? ?? false,
  );
}

class EmergencyEvent {
  EmergencyEvent({
    required this.id,
    required this.createdAt,
    required this.concernKey,
    this.status = EmergencyStatus.awaitingConfirmation,
    this.resolvedAt,
    List<String>? log,
  }) : log = log ?? [];

  final String id;
  final DateTime createdAt;

  /// Localization key describing what was reported (not a diagnosis).
  final String concernKey;
  EmergencyStatus status;
  DateTime? resolvedAt;

  /// Localization keys of every step taken, all simulated actions included.
  final List<String> log;

  bool get isActive =>
      status == EmergencyStatus.awaitingConfirmation || status == EmergencyStatus.countdown;

  Map<String, Object?> toJson() => {
    'id': id,
    'createdAt': createdAt.toIso8601String(),
    'concernKey': concernKey,
    'status': status.name,
    'resolvedAt': resolvedAt?.toIso8601String(),
    'log': log,
  };

  factory EmergencyEvent.fromJson(Map<String, dynamic> j) => EmergencyEvent(
    id: j['id'] as String,
    createdAt: _date(j['createdAt']),
    concernKey: j['concernKey'] as String,
    status: enumByName(EmergencyStatus.values, j['status'], EmergencyStatus.unconfirmedConcern),
    resolvedAt: _optDate(j['resolvedAt']),
    log: (j['log'] as List? ?? []).cast<String>().toList(),
  );
}

class ConversationMessage {
  const ConversationMessage({
    required this.id,
    required this.fromElder,
    required this.text,
    required this.at,
  });
  final String id;
  final bool fromElder;
  final String text;
  final DateTime at;

  Map<String, Object?> toJson() => {
    'id': id,
    'fromElder': fromElder,
    'text': text,
    'at': at.toIso8601String(),
  };

  factory ConversationMessage.fromJson(Map<String, dynamic> j) => ConversationMessage(
    id: j['id'] as String,
    fromElder: j['fromElder'] as bool,
    text: j['text'] as String,
    at: _date(j['at']),
  );
}

/// A guardian notification. The prototype never delivers these externally.
class GuardianAlert {
  const GuardianAlert({
    required this.id,
    required this.category,
    required this.messageKey,
    required this.params,
    required this.at,
    this.simulated = true,
  });
  final String id;
  final AlertCategory category;
  final String messageKey;
  final Map<String, String> params;
  final DateTime at;
  final bool simulated;

  Map<String, Object?> toJson() => {
    'id': id,
    'category': category.name,
    'messageKey': messageKey,
    'params': params,
    'at': at.toIso8601String(),
    'simulated': simulated,
  };

  factory GuardianAlert.fromJson(Map<String, dynamic> j) => GuardianAlert(
    id: j['id'] as String,
    category: enumByName(AlertCategory.values, j['category'], AlertCategory.medicine),
    messageKey: j['messageKey'] as String,
    params: Map<String, String>.from(j['params'] as Map),
    at: _date(j['at']),
    simulated: j['simulated'] as bool? ?? true,
  );
}

/// Timeline entry. Stored as a key so it renders in the viewer's language.
class ActivityEntry {
  const ActivityEntry({
    required this.id,
    required this.type,
    required this.messageKey,
    this.params = const {},
    required this.at,
  });
  final String id;
  final ActivityType type;
  final String messageKey;
  final Map<String, String> params;
  final DateTime at;

  Map<String, Object?> toJson() => {
    'id': id,
    'type': type.name,
    'messageKey': messageKey,
    'params': params,
    'at': at.toIso8601String(),
  };

  factory ActivityEntry.fromJson(Map<String, dynamic> j) => ActivityEntry(
    id: j['id'] as String,
    type: enumByName(ActivityType.values, j['type'], ActivityType.system),
    messageKey: j['messageKey'] as String,
    params: Map<String, String>.from(j['params'] as Map? ?? {}),
    at: _date(j['at']),
  );
}

class DailySummary {
  const DailySummary({
    required this.id,
    required this.day,
    required this.generatedAt,
    required this.taken,
    required this.pending,
    required this.unconfirmed,
    required this.missed,
    required this.moods,
    required this.scamChecks,
    required this.suspiciousMessages,
    required this.emergencyEvents,
    required this.interactions,
  });
  final String id;
  final String day;
  final DateTime generatedAt;
  final int taken, pending, unconfirmed, missed;
  final List<Mood> moods;
  final int scamChecks, suspiciousMessages, emergencyEvents, interactions;

  Map<String, Object?> toJson() => {
    'id': id,
    'day': day,
    'generatedAt': generatedAt.toIso8601String(),
    'taken': taken,
    'pending': pending,
    'unconfirmed': unconfirmed,
    'missed': missed,
    'moods': moods.map((m) => m.name).toList(),
    'scamChecks': scamChecks,
    'suspiciousMessages': suspiciousMessages,
    'emergencyEvents': emergencyEvents,
    'interactions': interactions,
  };

  factory DailySummary.fromJson(Map<String, dynamic> j) => DailySummary(
    id: j['id'] as String,
    day: j['day'] as String,
    generatedAt: _date(j['generatedAt']),
    taken: j['taken'] as int,
    pending: j['pending'] as int,
    unconfirmed: j['unconfirmed'] as int,
    missed: j['missed'] as int,
    moods: (j['moods'] as List).map((m) => enumByName(Mood.values, m, Mood.low)).toList(),
    scamChecks: j['scamChecks'] as int,
    suspiciousMessages: j['suspiciousMessages'] as int,
    emergencyEvents: j['emergencyEvents'] as int,
    interactions: j['interactions'] as int,
  );
}
