class ElderProfile {
  final String name, language, greetingStyle;
  final double voiceSpeed, textScale;
  final bool highContrast, devotional, mealReminders, moodCheckins, dailySummary;
  const ElderProfile({
    this.name = 'Amma', this.language = 'te', this.greetingStyle = 'warm',
    this.voiceSpeed = 0.45, this.textScale = 1.2, this.highContrast = false,
    this.devotional = true, this.mealReminders = true, this.moodCheckins = true, this.dailySummary = true,
  });
  ElderProfile copyWith({String? name, String? language, double? voiceSpeed, double? textScale, bool? highContrast, bool? devotional, bool? mealReminders, bool? moodCheckins, bool? dailySummary}) =>
      ElderProfile(name: name ?? this.name, language: language ?? this.language, greetingStyle: greetingStyle, voiceSpeed: voiceSpeed ?? this.voiceSpeed,
          textScale: textScale ?? this.textScale, highContrast: highContrast ?? this.highContrast, devotional: devotional ?? this.devotional,
          mealReminders: mealReminders ?? this.mealReminders, moodCheckins: moodCheckins ?? this.moodCheckins, dailySummary: dailySummary ?? this.dailySummary);
  Map<String, dynamic> toJson() => {'name': name, 'language': language, 'greetingStyle': greetingStyle, 'voiceSpeed': voiceSpeed, 'textScale': textScale, 'highContrast': highContrast, 'devotional': devotional, 'mealReminders': mealReminders, 'moodCheckins': moodCheckins, 'dailySummary': dailySummary};
  factory ElderProfile.fromJson(Map j) => ElderProfile(name: j['name'], language: j['language'], greetingStyle: j['greetingStyle'], voiceSpeed: (j['voiceSpeed'] as num).toDouble(), textScale: (j['textScale'] as num).toDouble(), highContrast: j['highContrast'], devotional: j['devotional'], mealReminders: j['mealReminders'], moodCheckins: j['moodCheckins'], dailySummary: j['dailySummary']);
}
