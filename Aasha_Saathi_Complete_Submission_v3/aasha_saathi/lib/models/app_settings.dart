import 'package:aasha_saathi/core/util.dart';

enum ThemePreference { light, dark, system }

enum SpiritualPreference { hanumanChalisa, gita, peaceful }

/// All preferences. There is deliberately no switch that disables emergency
/// help or emergency alerts.
class AppSettings {
  AppSettings({
    this.onboarded = false,
    this.demoMode = true,
    this.guardianMode = false,
    this.textScale = 1.0,
    this.highContrast = false,
    this.theme = ThemePreference.light,
    this.reduceMotion = false,
    this.speakReplies = true,
    this.voiceSpeed = 0.9,
    this.voiceVolume = 1.0,
    this.assistantVoice = '',
    this.preferGnaniVoice = false,
    this.useCloudAi = false,
    this.repeatAfterMinutes = 10,
    this.missedAfterMinutes = 120,
    this.devotionalEnabled = true,
    this.suggestionsEnabled = true,
    this.mealRemindersEnabled = false,
    this.dailySummaryEnabled = true,
    this.moodCheckInEnabled = true,
    this.summaryHour = 20,
    this.spiritualPreference = SpiritualPreference.hanumanChalisa,
    this.notifyMedicine = true,
    this.notifyScam = true,
    this.notifyMood = false,
    this.shareMoodWithGuardian = true,
    this.storeConversation = false,
    this.storeScamText = false,
    this.retentionDays = 30,
  });

  bool onboarded, demoMode, guardianMode;
  double textScale;
  bool highContrast;
  ThemePreference theme;
  bool reduceMotion;
  bool speakReplies;
  double voiceSpeed, voiceVolume;
  String assistantVoice;
  bool preferGnaniVoice, useCloudAi;
  int repeatAfterMinutes, missedAfterMinutes;
  bool devotionalEnabled,
      suggestionsEnabled,
      mealRemindersEnabled,
      dailySummaryEnabled,
      moodCheckInEnabled;
  int summaryHour;
  SpiritualPreference spiritualPreference;
  bool notifyMedicine, notifyScam, notifyMood;
  bool shareMoodWithGuardian, storeConversation, storeScamText;
  int retentionDays;

  Map<String, Object?> toJson() => {
    'onboarded': onboarded,
    'demoMode': demoMode,
    'guardianMode': guardianMode,
    'textScale': textScale,
    'highContrast': highContrast,
    'theme': theme.name,
    'reduceMotion': reduceMotion,
    'speakReplies': speakReplies,
    'voiceSpeed': voiceSpeed,
    'voiceVolume': voiceVolume,
    'assistantVoice': assistantVoice,
    'preferGnaniVoice': preferGnaniVoice,
    'useCloudAi': useCloudAi,
    'repeatAfterMinutes': repeatAfterMinutes,
    'missedAfterMinutes': missedAfterMinutes,
    'devotionalEnabled': devotionalEnabled,
    'suggestionsEnabled': suggestionsEnabled,
    'mealRemindersEnabled': mealRemindersEnabled,
    'dailySummaryEnabled': dailySummaryEnabled,
    'moodCheckInEnabled': moodCheckInEnabled,
    'summaryHour': summaryHour,
    'spiritualPreference': spiritualPreference.name,
    'notifyMedicine': notifyMedicine,
    'notifyScam': notifyScam,
    'notifyMood': notifyMood,
    'shareMoodWithGuardian': shareMoodWithGuardian,
    'storeConversation': storeConversation,
    'storeScamText': storeScamText,
    'retentionDays': retentionDays,
  };

  factory AppSettings.fromJson(Map<String, dynamic> j) {
    final d = AppSettings();
    bool b(String k, bool v) => j[k] as bool? ?? v;
    int i(String k, int v) => j[k] as int? ?? v;
    double n(String k, double v) => (j[k] as num?)?.toDouble() ?? v;
    return AppSettings(
      onboarded: b('onboarded', d.onboarded),
      demoMode: b('demoMode', d.demoMode),
      guardianMode: b('guardianMode', d.guardianMode),
      textScale: n('textScale', d.textScale),
      highContrast: b('highContrast', d.highContrast),
      theme: enumByName(ThemePreference.values, j['theme'], d.theme),
      reduceMotion: b('reduceMotion', d.reduceMotion),
      speakReplies: b('speakReplies', d.speakReplies),
      voiceSpeed: n('voiceSpeed', d.voiceSpeed),
      voiceVolume: n('voiceVolume', d.voiceVolume),
      assistantVoice: j['assistantVoice'] as String? ?? d.assistantVoice,
      preferGnaniVoice: b('preferGnaniVoice', d.preferGnaniVoice),
      useCloudAi: b('useCloudAi', d.useCloudAi),
      repeatAfterMinutes: i('repeatAfterMinutes', d.repeatAfterMinutes),
      missedAfterMinutes: i('missedAfterMinutes', d.missedAfterMinutes),
      devotionalEnabled: b('devotionalEnabled', d.devotionalEnabled),
      suggestionsEnabled: b('suggestionsEnabled', d.suggestionsEnabled),
      mealRemindersEnabled: b('mealRemindersEnabled', d.mealRemindersEnabled),
      dailySummaryEnabled: b('dailySummaryEnabled', d.dailySummaryEnabled),
      moodCheckInEnabled: b('moodCheckInEnabled', d.moodCheckInEnabled),
      summaryHour: i('summaryHour', d.summaryHour),
      spiritualPreference: enumByName(
        SpiritualPreference.values,
        j['spiritualPreference'],
        d.spiritualPreference,
      ),
      notifyMedicine: b('notifyMedicine', d.notifyMedicine),
      notifyScam: b('notifyScam', d.notifyScam),
      notifyMood: b('notifyMood', d.notifyMood),
      shareMoodWithGuardian: b('shareMoodWithGuardian', d.shareMoodWithGuardian),
      storeConversation: b('storeConversation', d.storeConversation),
      storeScamText: b('storeScamText', d.storeScamText),
      retentionDays: i('retentionDays', d.retentionDays),
    );
  }
}
