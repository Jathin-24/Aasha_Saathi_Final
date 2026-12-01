import 'package:aasha_saathi/app/app_model.dart';
import 'package:aasha_saathi/app/assistant_controller.dart';
import 'package:aasha_saathi/models/models.dart';
import 'package:aasha_saathi/widgets/common.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ScamScreen extends StatefulWidget {
  const ScamScreen({super.key});

  @override
  State<ScamScreen> createState() => _ScamScreenState();
}

class _ScamScreenState extends State<ScamScreen> {
  final _input = TextEditingController();

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final model = AppScope.of(context);
    final shared = model.sharedText;
    if (shared != null) {
      model.sharedText = null;
      _input.text = shared;
    }
  }

  Future<void> _paste() async {
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      if (mounted && data?.text != null) setState(() => _input.text = data!.text!);
    } on PlatformException {
      // Browsers may block clipboard reads; long-press paste still works.
    }
  }

  @override
  Widget build(BuildContext context) {
    final model = AppScope.of(context);
    final app = model.controller;
    final s = model.s;
    final theme = Theme.of(context);
    final result = app.lastScam;
    final listening = app.phase == AssistantPhase.listening;

    return PageBody(
      children: [
        Text(s('scamIntro'), style: theme.textTheme.titleLarge),
        const SizedBox(height: 10),
        TextField(
          key: const Key('scamInput'),
          controller: _input,
          minLines: 4,
          maxLines: 8,
          maxLength: 2000,
          style: theme.textTheme.bodyLarge,
        ),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            OutlinedButton.icon(
              onPressed: _paste,
              icon: const Icon(Icons.paste),
              label: Text(s('paste')),
            ),
            OutlinedButton.icon(
              onPressed: () => app.toggleListening(
                onTranscript: (text) {
                  if (mounted) _input.text = text;
                },
              ),
              icon: Icon(listening ? Icons.stop : Icons.mic),
              label: Text(s(listening ? 'tapToStop' : 'speak')),
            ),
          ],
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          key: const Key('scamCheck'),
          onPressed: () => app.checkMessage(_input.text),
          icon: const Icon(Icons.shield_outlined, size: 30),
          label: Text(s('check')),
        ),
        if (app.noticeKey != null) Notice(s(app.noticeKey!), icon: Icons.warning_amber),
        if (result != null)
          SectionCard(
            children: [
              Semantics(
                liveRegion: true,
                child: StatusLabel(
                  icon: switch (result.risk) {
                    ScamRisk.suspicious => Icons.dangerous,
                    ScamRisk.needsVerification => Icons.help,
                    ScamRisk.safeLooking => Icons.search,
                  },
                  text: s('risk_${result.risk.name}'),
                  color: result.risk == ScamRisk.suspicious ? theme.colorScheme.error : null,
                ),
              ),
              const SizedBox(height: 14),
              Text(s('reasons'), style: theme.textTheme.titleMedium),
              for (final key in result.reasonKeys)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text('• ${s(key)}', style: theme.textTheme.bodyLarge),
                ),
              const SizedBox(height: 14),
              Text(s('recommended'), style: theme.textTheme.titleMedium),
              Text(s('reply_scam_${result.risk.name}'), style: theme.textTheme.titleLarge),
              const SizedBox(height: 14),
              StatusLabel(
                icon: result.guardianNotified ? Icons.mark_email_read : Icons.notifications_off,
                text: s(result.guardianNotified ? 'guardianAlerted' : 'guardianNotAlerted'),
              ),
            ],
          ),
      ],
    );
  }
}
