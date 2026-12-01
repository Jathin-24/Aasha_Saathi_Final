import 'package:aasha_saathi/app/app_model.dart';
import 'package:aasha_saathi/core/util.dart';
import 'package:aasha_saathi/models/models.dart';
import 'package:aasha_saathi/widgets/common.dart';
import 'package:flutter/material.dart';

/// Guardian-only medicine schedule. Saving requires an explicit confirmation.
/// There is no dosage field on purpose.
class MedicineScheduleEditor extends StatelessWidget {
  const MedicineScheduleEditor({super.key});

  @override
  Widget build(BuildContext context) {
    final model = AppScope.of(context);
    final s = model.s;
    final app = model.controller;
    return SectionCard(
      title: s('secMedicines'),
      icon: Icons.edit_calendar,
      children: [
        for (final m in app.repo.medicines)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('${m.name} · ${hhmm(m.hour, m.minute)}'),
            subtitle: Text(
              [
                s('type_${m.type.name}'),
                if (m.active) s('medActive'),
                if (m.remind) s('medRemind'),
              ].join(' · '),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: s('edit'),
                  icon: const Icon(Icons.edit),
                  onPressed: () => editMedicine(context, m),
                ),
                IconButton(
                  tooltip: s('delete'),
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () async {
                    if (await confirmDialog(context, '${s('delete')}: ${m.name}?')) {
                      await model.update(() => app.medicines.remove(m.id));
                    }
                  },
                ),
              ],
            ),
          ),
        OutlinedButton.icon(
          key: const Key('addMedicine'),
          icon: const Icon(Icons.add),
          label: Text(s('add')),
          onPressed: () => editMedicine(context, null),
        ),
      ],
    );
  }
}

Future<void> editMedicine(BuildContext context, Medicine? existing) async {
  final model = AppScope.of(context);
  final result = await showDialog<Medicine>(
    context: context,
    builder: (_) => _MedicineDialog(model, existing),
  );
  if (result == null || !context.mounted) return;
  final ok = await confirmDialog(
    context,
    '${result.name} · ${hhmm(result.hour, result.minute)}\n\n${model.s('confirmSchedule')}',
  );
  if (ok) await model.update(() => model.controller.medicines.upsert(result));
}

class _MedicineDialog extends StatefulWidget {
  const _MedicineDialog(this.model, this.existing);
  final AppModel model;
  final Medicine? existing;

  @override
  State<_MedicineDialog> createState() => _MedicineDialogState();
}

class _MedicineDialogState extends State<_MedicineDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.existing?.name);
  late var _type = widget.existing?.type ?? MedicineType.other;
  late var _time = TimeOfDay(
    hour: widget.existing?.hour ?? 8,
    minute: widget.existing?.minute ?? 0,
  );
  late var _remind = widget.existing?.remind ?? true;
  late var _active = widget.existing?.active ?? true;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.model.s;
    return AlertDialog(
      title: Text(s('secMedicines')),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  key: const Key('medName'),
                  controller: _name,
                  maxLength: 60,
                  decoration: InputDecoration(labelText: s('medName')),
                  validator: (v) => (v ?? '').trim().isEmpty ? s('required') : null,
                ),
                DropdownButtonFormField<MedicineType>(
                  initialValue: _type,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: s('medType')),
                  items: [
                    for (final t in MedicineType.values)
                      DropdownMenuItem(value: t, child: Text(s('type_${t.name}'))),
                  ],
                  onChanged: (v) => _type = v ?? _type,
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  icon: const Icon(Icons.schedule),
                  label: Text('${s('medTime')}: ${hhmm(_time.hour, _time.minute)}'),
                  onPressed: () async {
                    final picked = await showTimePicker(context: context, initialTime: _time);
                    if (picked != null && mounted) setState(() => _time = picked);
                  },
                ),
                SwitchListTile(
                  title: Text(s('medRemind')),
                  value: _remind,
                  onChanged: (v) => setState(() => _remind = v),
                ),
                SwitchListTile(
                  title: Text(s('medActive')),
                  value: _active,
                  onChanged: (v) => setState(() => _active = v),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(s('cancel'))),
        FilledButton(
          key: const Key('saveMedicine'),
          onPressed: () {
            if (!_form.currentState!.validate()) return;
            final now = widget.model.controller.repo.clock();
            Navigator.pop(
              context,
              Medicine(
                id: widget.existing?.id ?? newId('med', now),
                name: _name.text.trim(),
                type: _type,
                hour: _time.hour,
                minute: _time.minute,
                remind: _remind,
                active: _active,
                createdAt: widget.existing?.createdAt ?? now,
              ),
            );
          },
          child: Text(s('save')),
        ),
      ],
    );
  }
}

/// Contact management. The last emergency contact cannot be removed.
class ContactsEditor extends StatelessWidget {
  const ContactsEditor({super.key});

  @override
  Widget build(BuildContext context) {
    final model = AppScope.of(context);
    final s = model.s;
    final repo = model.controller.repo;
    return SectionCard(
      title: s('secContacts'),
      icon: Icons.contacts,
      children: [
        for (final g in repo.guardians)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('${g.name} · ${g.relation}'),
            subtitle: Text('${g.phone}${g.isEmergencyContact ? ' · ${s('isEmergency')}' : ''}'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: s('edit'),
                  icon: const Icon(Icons.edit),
                  onPressed: () => editContact(context, g),
                ),
                IconButton(
                  tooltip: s('delete'),
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () async {
                    if (g.isEmergencyContact &&
                        repo.guardians.where((x) => x.isEmergencyContact).length == 1) {
                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(SnackBar(content: Text(s('keepOneContact'))));
                      return;
                    }
                    if (await confirmDialog(context, '${s('delete')}: ${g.name}?')) {
                      await model.update(() => repo.guardians.removeWhere((x) => x.id == g.id));
                    }
                  },
                ),
              ],
            ),
          ),
        OutlinedButton.icon(
          icon: const Icon(Icons.person_add),
          label: Text(s('add')),
          onPressed: () => editContact(context, null),
        ),
      ],
    );
  }
}

Future<void> editContact(BuildContext context, Guardian? existing) async {
  final model = AppScope.of(context);
  final repo = model.controller.repo;
  final result = await showDialog<Guardian>(
    context: context,
    builder: (_) => _ContactDialog(model, existing),
  );
  if (result == null) return;
  final others = repo.guardians.where((g) => g.id != result.id);
  if (existing != null &&
      existing.isEmergencyContact &&
      !result.isEmergencyContact &&
      !others.any((g) => g.isEmergencyContact)) {
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(model.s('keepOneContact'))));
    }
    return;
  }
  await model.update(() {
    final i = repo.guardians.indexWhere((g) => g.id == result.id);
    if (i < 0) {
      repo.guardians.add(result);
    } else {
      repo.guardians[i] = result;
    }
  });
}

String? validatePhone(String? value) {
  final digits = (value ?? '').replaceAll(RegExp(r'[\s\-+()]'), '');
  return RegExp(r'^\d{7,15}$').hasMatch(digits) ? null : 'badPhone';
}

class _ContactDialog extends StatefulWidget {
  const _ContactDialog(this.model, this.existing);
  final AppModel model;
  final Guardian? existing;

  @override
  State<_ContactDialog> createState() => _ContactDialogState();
}

class _ContactDialogState extends State<_ContactDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.existing?.name);
  late final _phone = TextEditingController(text: widget.existing?.phone);
  late final _relation = TextEditingController(text: widget.existing?.relation);
  late var _emergency =
      widget.existing?.isEmergencyContact ??
      !widget.model.controller.repo.guardians.any((g) => g.isEmergencyContact);

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _relation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.model.s;
    return AlertDialog(
      title: Text(s('secContacts')),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _name,
                  maxLength: 60,
                  decoration: InputDecoration(labelText: s('contactName')),
                  validator: (v) => (v ?? '').trim().isEmpty ? s('required') : null,
                ),
                TextFormField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  maxLength: 20,
                  decoration: InputDecoration(labelText: s('contactPhone')),
                  validator: (v) => validatePhone(v) == null ? null : s('badPhone'),
                ),
                TextFormField(
                  controller: _relation,
                  maxLength: 30,
                  decoration: InputDecoration(labelText: s('contactRelation')),
                ),
                SwitchListTile(
                  title: Text(s('isEmergency')),
                  value: _emergency,
                  onChanged: (v) => setState(() => _emergency = v),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(s('cancel'))),
        FilledButton(
          onPressed: () {
            if (!_form.currentState!.validate()) return;
            final now = widget.model.controller.repo.clock();
            Navigator.pop(
              context,
              Guardian(
                id: widget.existing?.id ?? newId('guardian', now),
                name: _name.text.trim(),
                phone: _phone.text.trim(),
                relation: _relation.text.trim(),
                isEmergencyContact: _emergency,
                createdAt: widget.existing?.createdAt ?? now,
              ),
            );
          },
          child: Text(s('save')),
        ),
      ],
    );
  }
}
