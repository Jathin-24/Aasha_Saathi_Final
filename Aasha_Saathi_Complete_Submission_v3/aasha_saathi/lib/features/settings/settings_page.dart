import 'package:aasha_saathi/app/app_model.dart';
import 'package:aasha_saathi/core/config.dart';
import 'package:aasha_saathi/features/settings/editors.dart';
import 'package:aasha_saathi/features/settings/preference_widgets.dart';
import 'package:aasha_saathi/models/app_settings.dart';
import 'package:aasha_saathi/widgets/common.dart';
import 'package:flutter/material.dart';

/// Opened from the guardian dashboard only. Not a primary destination.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final model = AppScope.of(context);
    final repo = model.controller.repo;
    final settings = repo.settings;
    final s = model.s;

    Widget toggle(String key, bool value, void Function(bool) set) => SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(s(key)),
      value: value,
      onChanged: (v) => model.update(() => set(v)),
    );

    Widget number(String key, int value, List<int> options, void Function(int) set) => Choice<int>(
      label: s(key),
      value: value,
      options: {for (final o in options) o: '$o'},
      onChanged: (v) => model.update(() => set(v)),
    );

    return Scaffold(
      appBar: AppBar(title: Text(s('settings'))),
      body: PageBody(
        children: [
          SectionCard(
            title: s('secProfile'),
            icon: Icons.elderly,
            children: [
              TextFormField(
                initialValue: repo.profile.name,
                maxLength: 40,
                decoration: InputDecoration(labelText: s('elderName')),
                onChanged: (v) => model.update(
                  () =>
                      repo.profile = repo.profile.copyWith(name: v.trim(), updatedAt: repo.clock()),
                ),
              ),
              const LanguageChoice(),
              const GreetingStyleChoice(),
            ],
          ),
          const ContactsEditor(),
          const MedicineScheduleEditor(),
          SectionCard(
            title: s('secAccess'),
            icon: Icons.accessibility_new,
            children: [
              Text('${s('textSize')}: ${(settings.textScale * 100).round()}%'),
              Slider(
                value: settings.textScale.clamp(0.9, 1.5),
                min: 0.9,
                max: 1.5,
                divisions: 6,
                onChanged: (v) => model.update(() => settings.textScale = v),
              ),
              toggle('highContrast', settings.highContrast, (v) => settings.highContrast = v),
              toggle('reduceMotion', settings.reduceMotion, (v) => settings.reduceMotion = v),
              Choice<ThemePreference>(
                label: s('themeLabel'),
                value: settings.theme,
                options: {
                  ThemePreference.light: s('themeLight'),
                  ThemePreference.dark: s('themeDark'),
                  ThemePreference.system: s('themeSystem'),
                },
                onChanged: (v) => model.update(() => settings.theme = v),
              ),
              const VoicePreferences(),
            ],
          ),
          SectionCard(
            title: s('secReminders'),
            icon: Icons.alarm,
            children: [
              number('repeatAfter', settings.repeatAfterMinutes, const [
                5,
                10,
                15,
                30,
              ], (v) => settings.repeatAfterMinutes = v),
              number('missedAfter', settings.missedAfterMinutes, const [
                60,
                120,
                180,
                240,
              ], (v) => settings.missedAfterMinutes = v),
              const SpiritualChoice(),
              toggle(
                'suggestions',
                settings.suggestionsEnabled,
                (v) => settings.suggestionsEnabled = v,
              ),
              toggle(
                'mealReminders',
                settings.mealRemindersEnabled,
                (v) => settings.mealRemindersEnabled = v,
              ),
              toggle(
                'moodCheckIns',
                settings.moodCheckInEnabled,
                (v) => settings.moodCheckInEnabled = v,
              ),
              toggle(
                'summaries',
                settings.dailySummaryEnabled,
                (v) => settings.dailySummaryEnabled = v,
              ),
              if (settings.dailySummaryEnabled)
                number('summaryTime', settings.summaryHour, const [
                  18,
                  19,
                  20,
                  21,
                ], (v) => settings.summaryHour = v),
            ],
          ),
          SectionCard(
            title: s('secPrivacy'),
            icon: Icons.privacy_tip_outlined,
            children: [
              toggle('alertMedicine', settings.notifyMedicine, (v) => settings.notifyMedicine = v),
              toggle('alertScam', settings.notifyScam, (v) => settings.notifyScam = v),
              toggle('alertMood', settings.notifyMood, (v) => settings.notifyMood = v),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.lock),
                title: Text(s('alertEmergencyLocked')),
              ),
              toggle(
                'shareMood',
                settings.shareMoodWithGuardian,
                (v) => settings.shareMoodWithGuardian = v,
              ),
              toggle(
                'storeConversation',
                settings.storeConversation,
                (v) => settings.storeConversation = v,
              ),
              toggle('storeScamText', settings.storeScamText, (v) => settings.storeScamText = v),
              number('retention', settings.retentionDays, const [
                7,
                30,
                90,
              ], (v) => settings.retentionDays = v),
              OutlinedButton.icon(
                icon: const Icon(Icons.delete_forever),
                label: Text(s('eraseData')),
                onPressed: () async {
                  if (await confirmDialog(context, s('eraseConfirm'))) {
                    await model.controller.cancelListening();
                    await repo.wipe();
                    model.controller.engine.context.clear();
                    model.controller.dispatcher.clearPending();
                    model.controller
                      ..heard = ''
                      ..reply = ''
                      ..lastScam = null;
                    await model.update(() {});
                    if (context.mounted) Navigator.of(context).popUntil((r) => r.isFirst);
                  }
                },
              ),
            ],
          ),
          SectionCard(
            title: s('secProviders'),
            icon: Icons.cloud_outlined,
            children: [
              toggle('demoModeSwitch', settings.demoMode, (v) => settings.demoMode = v),
              Text(s('demoModeHelp')),
              if (!AppConfig.hasBackend)
                Notice(s('noBackend'))
              else ...[
                Notice(s('cloudConsent')),
                toggle('useCloudAi', settings.useCloudAi, (v) => settings.useCloudAi = v),
                toggle(
                  'preferGnani',
                  settings.preferGnaniVoice,
                  (v) => settings.preferGnaniVoice = v,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
