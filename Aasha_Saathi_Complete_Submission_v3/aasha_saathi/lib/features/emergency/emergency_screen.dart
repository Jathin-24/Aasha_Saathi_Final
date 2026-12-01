import 'package:aasha_saathi/app/app_model.dart';
import 'package:aasha_saathi/app/theme.dart';
import 'package:aasha_saathi/core/util.dart';
import 'package:aasha_saathi/features/settings/editors.dart';
import 'package:aasha_saathi/models/models.dart';
import 'package:aasha_saathi/widgets/common.dart';
import 'package:flutter/material.dart';

class EmergencyEventTile extends StatelessWidget {
  const EmergencyEventTile(this.event, {super.key});
  final EmergencyEvent event;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context).s;
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: Text(s(event.concernKey), style: Theme.of(context).textTheme.titleMedium),
      subtitle: Text(
        '${dayKey(event.createdAt)} ${clockText(event.createdAt)} · ${s('emg_${event.status.name}')}',
      ),
      children: [
        for (final entry in event.log)
          ListTile(dense: true, leading: const Icon(Icons.circle, size: 10), title: Text(s(entry))),
      ],
    );
  }
}

class EmergencyScreen extends StatelessWidget {
  const EmergencyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final model = AppScope.of(context);
    final app = model.controller;
    final s = model.s;
    final theme = Theme.of(context);
    final active = app.emergency.active;
    final contact = app.repo.guardians.where((g) => g.isEmergencyContact).firstOrNull;
    final red = FilledButton.styleFrom(
      backgroundColor: AppColors.emergency,
      foregroundColor: Colors.white,
      minimumSize: const Size.fromHeight(76),
    );

    return PageBody(
      children: [
        Notice(s('simulatedOnly'), icon: Icons.warning_amber),
        if (active == null) ...[
          const SizedBox(height: 12),
          FilledButton(
            key: const Key('help'),
            style: red.copyWith(minimumSize: const WidgetStatePropertyAll(Size.fromHeight(150))),
            onPressed: app.pressHelp,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.sos, size: 60),
                Text(
                  s('needHelp'),
                  style: const TextStyle(fontSize: 28),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ] else
          SectionCard(
            children: [
              Semantics(
                liveRegion: true,
                child: Text(
                  active.status == EmergencyStatus.countdown
                      ? s('countdownTitle', {'seconds': '${app.emergency.secondsLeft}'})
                      : s('emergencyAskTitle'),
                  style: theme.textTheme.headlineMedium,
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                s(active.concernKey),
                style: theme.textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              if (active.status == EmergencyStatus.awaitingConfirmation) ...[
                Text(
                  s('answerWithin', {'seconds': '${app.emergency.secondsLeft}'}),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton(
                  key: const Key('emergencyYes'),
                  style: red,
                  onPressed: app.confirmEmergency,
                  child: Text(s('yesHelp'), textAlign: TextAlign.center),
                ),
                const SizedBox(height: 14),
                OutlinedButton(
                  key: const Key('emergencyNo'),
                  onPressed: app.cancelEmergency,
                  child: Text(s('noOk'), textAlign: TextAlign.center),
                ),
              ] else ...[
                const SizedBox(height: 16),
                FilledButton(
                  key: const Key('emergencyCancel'),
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(96)),
                  onPressed: app.cancelEmergency,
                  child: Text(s('cancel'), style: const TextStyle(fontSize: 28)),
                ),
              ],
            ],
          ),
        SectionCard(
          title: s('currentStatus'),
          icon: Icons.monitor_heart_outlined,
          children: [
            Text(
              active != null
                  ? s('emg_${active.status.name}')
                  : app.repo.emergencies.isEmpty
                  ? s('noActive')
                  : '${s('noActive')} · ${s('emg_${app.repo.emergencies.last.status.name}')}',
              style: theme.textTheme.titleMedium,
            ),
          ],
        ),
        SectionCard(
          title: s('emergencyContact'),
          icon: Icons.contact_phone,
          children: [
            Text(
              contact == null ? s('noContacts') : '${contact.name}\n${contact.phone}',
              style: theme.textTheme.titleLarge,
            ),
          ],
        ),
        SectionCard(
          title: s('guardians'),
          icon: Icons.family_restroom,
          children: [
            if (app.repo.guardians.isEmpty) Text(s('noContacts')),
            for (final g in app.repo.guardians)
              Text('${g.name} · ${g.relation} · ${g.phone}', style: theme.textTheme.bodyLarge),
          ],
        ),
        if (app.repo.settings.guardianMode) const ContactsEditor(),
        SectionCard(
          title: s('history'),
          icon: Icons.history,
          children: [
            if (app.repo.emergencies.isEmpty) Text(s('noEvents')),
            for (final e in app.repo.emergencies.reversed.take(20)) EmergencyEventTile(e),
          ],
        ),
      ],
    );
  }
}
