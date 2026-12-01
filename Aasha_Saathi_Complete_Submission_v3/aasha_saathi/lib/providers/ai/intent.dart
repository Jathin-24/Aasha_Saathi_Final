enum Intent {
  greet,
  confirmMedicine,
  medicineNotTaken,
  askMedicineTaken,
  medicineSchedule,
  missedMedicines,
  doseAdvice,
  checkScam,
  emergency,
  mood,
  spiritual,
  contacts,
  dailySummary,
  affirm,
  deny,
  thanks,
  chat,
  unknown,
}

/// The only actions the application can execute.
enum AppTool {
  getMedicineSchedule('get_medicine_schedule'),
  confirmMedicineTaken('confirm_medicine_taken'),
  getMissedMedicines('get_missed_medicines'),
  checkSuspiciousMessage('check_suspicious_message'),
  createEmergencyEvent('create_emergency_event'),
  getGuardianContacts('get_guardian_contacts'),
  createMoodEvent('create_mood_event'),
  retrieveSpiritualContent('retrieve_spiritual_content'),
  createDailySummary('create_daily_summary');

  const AppTool(this.wireName);
  final String wireName;

  static AppTool? fromWire(String? name) =>
      AppTool.values.where((t) => t.wireName == name).firstOrNull;
}

class ParsedIntent {
  const ParsedIntent(
    this.intent, {
    this.action,
    this.entities = const {},
    this.requiresConfirmation = false,
    this.response,
    this.fromCloud = false,
  });

  final Intent intent;
  final AppTool? action;
  final Map<String, String> entities;
  final bool requiresConfirmation;

  /// Free-text reply proposed by a cloud model, already validated.
  final String? response;
  final bool fromCloud;
}
