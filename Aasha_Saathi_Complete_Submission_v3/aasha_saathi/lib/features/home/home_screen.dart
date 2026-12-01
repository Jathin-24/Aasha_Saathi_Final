import 'package:aasha_saathi/app/app_model.dart';
import 'package:aasha_saathi/app/assistant_controller.dart';
import 'package:aasha_saathi/widgets/common.dart';
import 'package:flutter/material.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _input = TextEditingController();

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _send(AppModel model) {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    _input.clear();
    model.controller.handleUtterance(text);
  }

  @override
  Widget build(BuildContext context) {
    final model = AppScope.of(context);
    final app = model.controller;
    final s = model.s;
    final profile = app.repo.profile;
    final settings = app.repo.settings;
    final theme = Theme.of(context);
    final listening = app.phase == AssistantPhase.listening;
    final width = MediaQuery.sizeOf(context).width;
    final micSize = width < 600 ? 140.0 : 168.0;

    final phaseKey = switch (app.phase) {
      AssistantPhase.listening => 'listening',
      AssistantPhase.speaking => 'speaking',
      AssistantPhase.thinking => 'thinking',
      AssistantPhase.idle => 'tapToSpeak',
    };

    return PageBody(
      children: [
        const SizedBox(height: 4),
        Text(
          s.greeting(profile.greetingStyle, profile.name, app.repo.clock()),
          style: theme.textTheme.headlineSmall,
          textAlign: TextAlign.center,
        ),
        if (profile.name.isNotEmpty)
          Text(profile.name, style: theme.textTheme.titleMedium, textAlign: TextAlign.center),
        const SizedBox(height: 18),
        Center(
          child: Semantics(
            button: true,
            label: s(listening ? 'tapToStop' : 'tapToSpeak'),
            excludeSemantics: true,
            onTap: app.toggleListening,
            child: AnimatedContainer(
              duration: Duration(milliseconds: settings.reduceMotion ? 0 : 250),
              padding: EdgeInsets.all(listening ? 12 : 4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: listening ? theme.colorScheme.secondary : theme.colorScheme.outlineVariant,
                  width: listening ? 8 : 2,
                ),
              ),
              child: SizedBox.square(
                dimension: micSize,
                child: FilledButton(
                  key: const Key('mic'),
                  style: FilledButton.styleFrom(shape: const CircleBorder()),
                  onPressed: app.phase == AssistantPhase.thinking ? null : app.toggleListening,
                  child: Icon(switch (app.phase) {
                    AssistantPhase.listening => Icons.stop,
                    AssistantPhase.speaking => Icons.volume_up,
                    _ => Icons.mic,
                  }, size: micSize * 0.45),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Semantics(
          liveRegion: true,
          child: Text(s(phaseKey), style: theme.textTheme.titleLarge, textAlign: TextAlign.center),
        ),
        if (app.noticeKey != null) Notice(s(app.noticeKey!), icon: Icons.warning_amber),
        if (app.heard.isNotEmpty)
          SectionCard(
            title: s('youSaid'),
            icon: Icons.hearing,
            children: [Text(app.heard, style: theme.textTheme.titleLarge)],
          ),
        if (app.reply.isNotEmpty)
          SectionCard(
            title: s('aashaSays'),
            icon: Icons.favorite_outline,
            children: [
              Semantics(
                liveRegion: true,
                child: SelectableText(
                  app.reply,
                  key: const Key('reply'),
                  style: const TextStyle(fontSize: 25, height: 1.45, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          )
        else if (settings.suggestionsEnabled)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              s('suggestion'),
              style: theme.textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
          ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                key: const Key('homeInput'),
                controller: _input,
                style: theme.textTheme.titleMedium,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _send(model),
                decoration: InputDecoration(labelText: s('typeHere')),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              tooltip: s('send'),
              iconSize: 30,
              constraints: const BoxConstraints(minWidth: 64, minHeight: 64),
              onPressed: () => _send(model),
              icon: const Icon(Icons.send),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          '${s(app.activeVoice.statusKey)} · ${s(app.useCloudAi ? 'aiCloud' : 'aiLocal')}',
          style: theme.textTheme.bodySmall,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
