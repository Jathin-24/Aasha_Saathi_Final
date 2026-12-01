import 'package:aasha_saathi/app/app_model.dart';
import 'package:aasha_saathi/core/util.dart';
import 'package:aasha_saathi/features/emergency/emergency_screen.dart';
import 'package:aasha_saathi/features/medicine/medicine_screen.dart';
import 'package:aasha_saathi/features/settings/settings_page.dart';
import 'package:aasha_saathi/models/models.dart';
import 'package:aasha_saathi/widgets/common.dart';
import 'package:flutter/material.dart';

enum ActivityFilter { today, week, all }

class GuardianScreen extends StatefulWidget {
  const GuardianScreen({super.key});

  @override
  State<GuardianScreen> createState() => _GuardianScreenState();
}

class _GuardianScreenState extends State<GuardianScreen> {
  ActivityFilter filter = ActivityFilter.today;

  @override
  Widget build(BuildContext context) {
    final model = AppScope.of(context);
    final app = model.controller;
    final repo = app.repo;
    final s = model.s;
    final theme = Theme.of(context);

    if (!repo.settings.guardianMode) {
      return PageBody(
        children: [
          const SizedBox(height: 40),
          const Icon(Icons.family_restroom, size: 90),
          Text(
            s('guardianGateTitle'),
            style: theme.textTheme.headlineMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),
          Text(
            s('guardianGateBody'),
            style: theme.textTheme.bodyLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          FilledButton(
            key: const Key('enterGuardian'),
            onPressed: () => model.update(() => repo.settings.guardianMode = true),
            child: Text(s('enterGuardian'), textAlign: TextAlign.center),
          ),
          Notice(s('roleNote'), icon: Icons.lock_open),
        ],
      );
    }

    final now = repo.clock();
    bool inRange(DateTime t) => switch (filter) {
      ActivityFilter.today => dayKey(t) == dayKey(now),
      // Today plus the six previous calendar days.
      ActivityFilter.week => !t.isBefore(DateTime(now.year, now.month, now.day - 6)),
      ActivityFilter.all => true,
    };
    String when(DateTime t) =>
        filter == ActivityFilter.today ? clockText(t) : '${dayKey(t)} ${clockText(t)}';

    final today = app.medicines.today();
    final doses = filter == ActivityFilter.today
        ? today
        : (repo.medicineEvents.where((e) => inRange(e.scheduledAt)).toList()
            ..sort((a, b) => b.scheduledAt.compareTo(a.scheduledAt)));
    final moods = repo.settings.shareMoodWithGuardian
        ? repo.moods.where((e) => e.shared && inRange(e.at)).toList()
        : <MoodEvent>[];
    final scams = repo.scams.where((e) => inRange(e.at)).toList();
    final emergencies = repo.emergencies.where((e) => inRange(e.createdAt)).toList();
    final alerts = repo.alerts.where((e) => inRange(e.at)).toList();
    // Private mood entries are hidden from the guardian view entirely.
    final timeline = repo.activity
        .where(
          (a) =>
              inRange(a.at) && (repo.settings.shareMoodWithGuardian || a.type != ActivityType.mood),
        )
        .toList();
    final summary = repo.summaries.where((d) => d.day == dayKey(now)).firstOrNull;

    Widget list<T>(String titleKey, IconData icon, List<T> items, Widget Function(T) build) =>
        SectionCard(
          title: '${s(titleKey)} (${items.length})',
          icon: icon,
          children: [
            if (items.isEmpty) Text(s('noEvents')),
            for (final item in items.reversed.take(30)) build(item),
          ],
        );

    Widget line(String title, String subtitle, [IconData? icon]) => ListTile(
      contentPadding: EdgeInsets.zero,
      leading: icon == null ? null : Icon(icon),
      title: Text(title, style: theme.textTheme.bodyLarge),
      subtitle: Text(subtitle),
    );

    final cards = <Widget>[
      SectionCard(
        title: s('navMedicine'),
        icon: Icons.medication,
        children: [
          Wrap(
            spacing: 18,
            runSpacing: 8,
            children: [
              for (final st in DoseStatus.values)
                StatusLabel(
                  icon: doseIcon(st),
                  text: '${s('status_${st.name}')}: ${doses.where((d) => d.status == st).length}',
                ),
            ],
          ),
          for (final d in doses.take(30))
            line(
              d.medicineName,
              '${when(d.scheduledAt)} · ${s('status_${d.status.name}')}',
              doseIcon(d.status),
            ),
        ],
      ),
      list<GuardianAlert>(
        'alerts',
        Icons.notifications,
        alerts,
        (a) => line(s(a.messageKey, a.params), when(a.at)),
      ),
      list<MoodEvent>(
        'moodEvents',
        Icons.mood,
        moods,
        (m) => line(s('mood_${m.mood.name}'), when(m.at)),
      ),
      list<ScamEvent>(
        'scamAlerts',
        Icons.shield,
        scams,
        (e) => line(
          s('risk_${e.risk.name}'),
          [when(e.at), if (e.excerpt.isNotEmpty) e.excerpt].join('\n'),
        ),
      ),
      SectionCard(
        title: '${s('emergencyEvents')} (${emergencies.length})',
        icon: Icons.sos,
        children: [
          if (emergencies.isEmpty) Text(s('noEvents')),
          for (final e in emergencies.reversed.take(20)) EmergencyEventTile(e),
        ],
      ),
      list<ActivityEntry>(
        'timeline',
        Icons.timeline,
        timeline,
        (a) => line(s(a.messageKey, a.params), when(a.at)),
      ),
    ];

    return PageBody(
      maxWidth: 1100,
      children: [
        SectionCard(
          title: repo.profile.name.isEmpty ? s('secProfile') : repo.profile.name,
          icon: Icons.elderly,
          children: [
            Text(repo.profile.language.nativeName, style: theme.textTheme.bodyLarge),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                FilledButton.icon(
                  key: const Key('openSettings'),
                  icon: const Icon(Icons.settings),
                  label: Text(s('settings')),
                  onPressed: () => Navigator.of(
                    context,
                  ).push(MaterialPageRoute<void>(builder: (_) => const SettingsPage())),
                ),
                OutlinedButton.icon(
                  icon: const Icon(Icons.logout),
                  label: Text(s('exitGuardian')),
                  onPressed: () => model.update(() => repo.settings.guardianMode = false),
                ),
              ],
            ),
          ],
        ),
        Notice(s('roleNote'), icon: Icons.lock_open),
        if (repo.settings.dailySummaryEnabled)
          SectionCard(
            title: s('dailySummary'),
            icon: Icons.summarize,
            children: [
              if (summary != null) ...[
                Text(
                  app.dispatcher.summaryText(summary),
                  key: const Key('summaryText'),
                  style: theme.textTheme.bodyLarge,
                ),
                Text(clockText(summary.generatedAt)),
              ],
              const SizedBox(height: 8),
              OutlinedButton(onPressed: app.createSummary, child: Text(s('generateSummary'))),
            ],
          ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (value, key) in const [
              (ActivityFilter.today, 'filterToday'),
              (ActivityFilter.week, 'filterWeek'),
              (ActivityFilter.all, 'filterAll'),
            ])
              ChoiceChip(
                label: Padding(padding: const EdgeInsets.all(8), child: Text(s(key))),
                selected: filter == value,
                onSelected: (_) => setState(() => filter = value),
              ),
          ],
        ),
        LayoutBuilder(
          builder: (context, box) {
            if (box.maxWidth < 820) {
              return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: cards);
            }
            return Wrap(
              spacing: 14,
              children: [
                for (final card in cards) SizedBox(width: (box.maxWidth - 14) / 2, child: card),
              ],
            );
          },
        ),
      ],
    );
  }
}
