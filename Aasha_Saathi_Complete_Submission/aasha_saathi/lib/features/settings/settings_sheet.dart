import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/providers.dart';
import '../../localization/strings.dart';

class SettingsSheet extends ConsumerStatefulWidget {
  const SettingsSheet({super.key});
  @override
  ConsumerState<SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends ConsumerState<SettingsSheet> {
  late var p = ref.read(servicesProvider).profile();
  late final _name = TextEditingController(text: p.name);
  Future<void> _save() async { await ref.read(servicesProvider).saveProfile(p); ref.read(assistantProvider).refresh(); setState(() {}); }

  @override
  Widget build(BuildContext context) => SafeArea(child: ListView(padding: const EdgeInsets.all(20), shrinkWrap: true, children: [
        const Text('Settings', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
        TextField(controller: _name, decoration: const InputDecoration(labelText: 'Elder name'), onChanged: (v) { p = p.copyWith(name: v); _save(); }),
        const SizedBox(height: 12),
        SegmentedButton<String>(segments: [for (final l in AppLang.values) ButtonSegment(value: l.code, label: Text(l.label))], selected: {p.language}, onSelectionChanged: (s) { p = p.copyWith(language: s.first); _save(); }),
        ListTile(title: const Text('Voice speed'), subtitle: Slider(value: p.voiceSpeed, min: .2, max: .8, onChanged: (v) { p = p.copyWith(voiceSpeed: v); _save(); })),
        ListTile(title: const Text('Text size'), subtitle: Slider(value: p.textScale, min: 1, max: 1.6, onChanged: (v) { p = p.copyWith(textScale: v); _save(); })),
        SwitchListTile(title: const Text('High contrast'), value: p.highContrast, onChanged: (v) { p = p.copyWith(highContrast: v); _save(); }),
        SwitchListTile(title: const Text('Devotional content'), value: p.devotional, onChanged: (v) { p = p.copyWith(devotional: v); _save(); }),
        SwitchListTile(title: const Text('Meal reminders'), value: p.mealReminders, onChanged: (v) { p = p.copyWith(mealReminders: v); _save(); }),
        SwitchListTile(title: const Text('Mood check-ins'), value: p.moodCheckins, onChanged: (v) { p = p.copyWith(moodCheckins: v); _save(); }),
        SwitchListTile(title: const Text('Daily summary'), value: p.dailySummary, onChanged: (v) { p = p.copyWith(dailySummary: v); _save(); }),
        const ListTile(leading: Icon(Icons.lock), title: Text('Emergency access cannot be turned off.')),
      ]));
}
