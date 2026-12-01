import 'package:aasha_saathi/app/app_model.dart';
import 'package:aasha_saathi/core/util.dart';
import 'package:aasha_saathi/features/settings/editors.dart';
import 'package:aasha_saathi/features/settings/preference_widgets.dart';
import 'package:aasha_saathi/models/models.dart';
import 'package:aasha_saathi/widgets/common.dart';
import 'package:flutter/material.dart';

/// Seven short steps, one question at a time. Meant for a family member.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const _titles = [
    'elderName',
    'language',
    'guardianDetails',
    'emergencyContact',
    'secMedicines',
    'spiritualPref',
    'secAccess',
  ];
  var _step = 0;
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _gName = TextEditingController();
  final _gPhone = TextEditingController();
  final _gRelation = TextEditingController();
  final _eName = TextEditingController();
  final _ePhone = TextEditingController();
  var _sameContact = true;

  @override
  void dispose() {
    for (final c in [_name, _gName, _gPhone, _gRelation, _eName, _ePhone]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _next(AppModel model) async {
    if (!(_form.currentState?.validate() ?? true)) return;
    final repo = model.controller.repo;
    final now = repo.clock();
    await model.update(() {
      if (_step == 0) {
        repo.profile = repo.profile.copyWith(name: _name.text.trim(), updatedAt: now);
      }
      if (_step == 3) {
        repo.guardians = [
          Guardian(
            id: newId('guardian', now),
            name: _gName.text.trim(),
            phone: _gPhone.text.trim(),
            relation: _gRelation.text.trim(),
            isEmergencyContact: _sameContact,
            createdAt: now,
          ),
          if (!_sameContact)
            Guardian(
              id: newId('emergency', now),
              name: _eName.text.trim(),
              phone: _ePhone.text.trim(),
              isEmergencyContact: true,
              createdAt: now,
            ),
        ];
      }
      if (_step == _titles.length - 1) {
        repo.settings
          ..onboarded = true
          ..demoMode = false;
      }
    });
    if (mounted && _step < _titles.length - 1) setState(() => _step++);
  }

  @override
  Widget build(BuildContext context) {
    final model = AppScope.of(context);
    final s = model.s;
    final repo = model.controller.repo;
    final theme = Theme.of(context);

    Widget field(
      TextEditingController c,
      String key, {
      bool phone = false,
      bool optional = false,
    }) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: TextFormField(
        controller: c,
        keyboardType: phone ? TextInputType.phone : TextInputType.name,
        style: theme.textTheme.titleMedium,
        decoration: InputDecoration(labelText: s(key)),
        validator: (v) {
          if (optional) return null;
          if (phone) return validatePhone(v) == null ? null : s('badPhone');
          return (v ?? '').trim().isEmpty ? s('required') : null;
        },
      ),
    );

    final content = switch (_step) {
      0 => [field(_name, 'elderName'), const GreetingStyleChoice()],
      1 => [const LanguageChoice()],
      2 => [
        field(_gName, 'contactName'),
        field(_gPhone, 'contactPhone', phone: true),
        field(_gRelation, 'contactRelation', optional: true),
      ],
      3 => [
        SwitchListTile(
          title: Text(s('sameAsGuardian')),
          value: _sameContact,
          onChanged: (v) => setState(() => _sameContact = v),
        ),
        if (!_sameContact) ...[
          field(_eName, 'contactName'),
          field(_ePhone, 'contactPhone', phone: true),
        ],
      ],
      4 => [Text(s('addLater')), const MedicineScheduleEditor()],
      5 => [const SpiritualChoice()],
      _ => [const VoicePreferences()],
    };

    return Scaffold(
      appBar: AppBar(title: Text(s('setupTitle'))),
      body: SafeArea(
        child: PageBody(
          maxWidth: 560,
          children: [
            if (_step == 0) ...[
              Text(s('tagline'), style: theme.textTheme.titleMedium, textAlign: TextAlign.center),
              const SizedBox(height: 14),
              FilledButton.icon(
                key: const Key('loadDemo'),
                icon: const Icon(Icons.play_circle, size: 30),
                label: Text(s('loadDemo'), textAlign: TextAlign.center),
                onPressed: () async {
                  await model.controller.loadDemo();
                  await model.update(() {});
                },
              ),
              const SizedBox(height: 8),
              const LanguageChoice(),
              const Divider(height: 32),
            ],
            LinearProgressIndicator(value: (_step + 1) / _titles.length, minHeight: 8),
            const SizedBox(height: 14),
            Text(
              '${_step + 1}/${_titles.length}  ${s(_titles[_step])}',
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: 10),
            Form(
              key: _form,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: content),
            ),
            if (_step == 6 && repo.guardians.isEmpty) Notice(s('noContacts')),
            const SizedBox(height: 18),
            Row(
              children: [
                if (_step > 0)
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => setState(() => _step--),
                      child: Text(s('back')),
                    ),
                  ),
                if (_step > 0) const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    key: const Key('onboardingNext'),
                    onPressed: () => _next(model),
                    child: Text(s(_step == _titles.length - 1 ? 'finish' : 'next')),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
