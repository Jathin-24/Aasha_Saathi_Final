import 'package:aasha_saathi/app/app_model.dart';
import 'package:aasha_saathi/models/app_settings.dart';
import 'package:aasha_saathi/models/models.dart';
import 'package:aasha_saathi/providers/voice/device_voice_provider.dart';
import 'package:flutter/material.dart';

class Choice<T> extends StatelessWidget {
  const Choice({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });
  final String label;
  final T value;
  final Map<T, String> options;
  final void Function(T) onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final o in options.entries)
              ChoiceChip(
                label: Padding(padding: const EdgeInsets.all(8), child: Text(o.value)),
                selected: o.key == value,
                onSelected: (_) => onChanged(o.key),
              ),
          ],
        ),
      ],
    ),
  );
}

class LanguageChoice extends StatelessWidget {
  const LanguageChoice({super.key});

  @override
  Widget build(BuildContext context) {
    final model = AppScope.of(context);
    final repo = model.controller.repo;
    return Choice<AppLanguage>(
      label: model.s('language'),
      value: repo.profile.language,
      options: {for (final l in AppLanguage.values) l: l.nativeName},
      onChanged: (v) => model.update(() {
        repo.profile = repo.profile.copyWith(language: v, updatedAt: repo.clock());
        repo.settings.assistantVoice = '';
        model.controller.reply = '';
      }),
    );
  }
}

class GreetingStyleChoice extends StatelessWidget {
  const GreetingStyleChoice({super.key});

  @override
  Widget build(BuildContext context) {
    final model = AppScope.of(context);
    final repo = model.controller.repo;
    final s = model.s;
    return Choice<GreetingStyle>(
      label: s('greetingStyle'),
      value: repo.profile.greetingStyle,
      options: {
        GreetingStyle.amma: s('styleAmma'),
        GreetingStyle.nanna: s('styleNanna'),
        GreetingStyle.byName: s('styleByName'),
      },
      onChanged: (v) => model.update(
        () => repo.profile = repo.profile.copyWith(greetingStyle: v, updatedAt: repo.clock()),
      ),
    );
  }
}

class SpiritualChoice extends StatelessWidget {
  const SpiritualChoice({super.key});

  @override
  Widget build(BuildContext context) {
    final model = AppScope.of(context);
    final settings = model.controller.repo.settings;
    final s = model.s;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwitchListTile(
          title: Text(s('devotional')),
          value: settings.devotionalEnabled,
          onChanged: (v) => model.update(() => settings.devotionalEnabled = v),
        ),
        if (settings.devotionalEnabled)
          Choice<SpiritualPreference>(
            label: s('spiritualPref'),
            value: settings.spiritualPreference,
            options: {
              SpiritualPreference.hanumanChalisa: s('prefHanuman'),
              SpiritualPreference.gita: s('prefGita'),
              SpiritualPreference.peaceful: s('prefPeaceful'),
            },
            onChanged: (v) => model.update(() => settings.spiritualPreference = v),
          ),
      ],
    );
  }
}

class VoicePreferences extends StatelessWidget {
  const VoicePreferences({super.key});

  @override
  Widget build(BuildContext context) {
    final model = AppScope.of(context);
    final app = model.controller;
    final settings = app.repo.settings;
    final s = model.s;
    final device = app.fallbackVoice;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwitchListTile(
          title: Text(s('speakReplies')),
          value: settings.speakReplies,
          onChanged: (v) => model.update(() => settings.speakReplies = v),
        ),
        Text('${s('voiceSpeed')}: ${settings.voiceSpeed.toStringAsFixed(2)}'),
        Slider(
          value: settings.voiceSpeed.clamp(0.6, 1.3),
          min: 0.6,
          max: 1.3,
          divisions: 14,
          label: settings.voiceSpeed.toStringAsFixed(2),
          onChanged: (v) => model.update(() => settings.voiceSpeed = v),
        ),
        Text('${s('voiceVolume')}: ${(settings.voiceVolume * 100).round()}%'),
        Slider(
          value: settings.voiceVolume.clamp(0.2, 1.0),
          min: 0.2,
          max: 1.0,
          divisions: 8,
          onChanged: (v) => model.update(() => settings.voiceVolume = v),
        ),
        if (device is DeviceVoiceProvider)
          FutureBuilder<List<String>>(
            future: device.voicesFor(app.repo.profile.language),
            builder: (context, snapshot) {
              final voices = snapshot.data ?? const <String>[];
              if (voices.isEmpty) return const SizedBox.shrink();
              return DropdownButtonFormField<String>(
                key: ValueKey('${app.repo.profile.language}${voices.length}'),
                initialValue: voices.contains(settings.assistantVoice)
                    ? settings.assistantVoice
                    : '',
                isExpanded: true,
                decoration: InputDecoration(labelText: s('assistantVoice')),
                items: [
                  DropdownMenuItem(value: '', child: Text(s('defaultVoice'))),
                  for (final v in voices.toSet())
                    DropdownMenuItem(
                      value: v,
                      child: Text(v, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (v) => model.update(() => settings.assistantVoice = v ?? ''),
              );
            },
          ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          icon: const Icon(Icons.volume_up),
          label: Text(s('testVoice')),
          onPressed: () => app.speak(
            s.greeting(app.repo.profile.greetingStyle, app.repo.profile.name, app.repo.clock()),
          ),
        ),
      ],
    );
  }
}
