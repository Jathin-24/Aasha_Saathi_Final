import 'package:aasha_saathi/app/app_model.dart';
import 'package:aasha_saathi/core/util.dart';
import 'package:aasha_saathi/features/settings/editors.dart';
import 'package:aasha_saathi/models/models.dart';
import 'package:aasha_saathi/widgets/common.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

IconData doseIcon(DoseStatus status) => switch (status) {
  DoseStatus.pending => Icons.schedule,
  DoseStatus.taken => Icons.check_circle,
  DoseStatus.unconfirmed => Icons.help,
  DoseStatus.missed => Icons.cancel,
};

class MedicineScreen extends StatelessWidget {
  const MedicineScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final model = AppScope.of(context);
    final app = model.controller;
    final s = model.s;
    final doses = app.medicines.today();
    final theme = Theme.of(context);
    int count(DoseStatus st) => doses.where((d) => d.status == st).length;

    return PageBody(
      children: [
        SectionCard(
          title: s('todaySummary'),
          icon: Icons.today,
          children: [
            Wrap(
              spacing: 22,
              runSpacing: 10,
              children: [
                for (final st in DoseStatus.values)
                  StatusLabel(icon: doseIcon(st), text: '${s('status_${st.name}')}: ${count(st)}'),
              ],
            ),
          ],
        ),
        if (doses.isEmpty) Notice(s('noMedicines')),
        for (final dose in doses)
          SectionCard(
            children: [
              Text(dose.medicineName, style: theme.textTheme.titleLarge),
              Text(
                '${clockText(dose.scheduledAt)} · ${s('type_${dose.type.name}')}',
                style: theme.textTheme.bodyLarge,
              ),
              const SizedBox(height: 8),
              StatusLabel(
                icon: doseIcon(dose.status),
                text: dose.takenAt == null
                    ? s('status_${dose.status.name}')
                    : '${s('status_taken')} · ${clockText(dose.takenAt!)}',
                color: dose.status == DoseStatus.missed ? theme.colorScheme.error : null,
              ),
              if (app.medicines.confirmable().contains(dose)) ...[
                const SizedBox(height: 12),
                FilledButton.icon(
                  key: Key('take-${dose.id}'),
                  icon: const Icon(Icons.check, size: 30),
                  label: Text(s('iTookIt')),
                  onPressed: () async {
                    if (await confirmDialog(
                      context,
                      s('confirmTakenQ', {'medicine': dose.medicineName}),
                    )) {
                      await app.confirmDose(dose.id);
                    }
                  },
                ),
              ],
            ],
          ),
        Notice(s('doseNote'), icon: Icons.medical_information_outlined),
        if (kIsWeb)
          Notice(s('webReminderNote'))
        else if (model.notifications?.supported ?? false)
          OutlinedButton.icon(
            icon: const Icon(Icons.notifications_active),
            label: Text(s('enableReminders')),
            onPressed: model.notifications!.requestPermission,
          ),
        if (app.repo.settings.guardianMode) const MedicineScheduleEditor(),
      ],
    );
  }
}
