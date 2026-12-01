import 'package:aasha_saathi/app/app_model.dart';
import 'package:aasha_saathi/app/assistant_controller.dart';
import 'package:aasha_saathi/widgets/common.dart';
import 'package:flutter/material.dart';

/// Hidden panel (long-press the logo). Every step goes through the same
/// services as normal use and its results are saved.
Future<void> showDemoPanel(BuildContext context) async {
  final model = AppScope.of(context);
  final s = model.s;
  final step = await showModalBottomSheet<DemoStep>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => FractionallySizedBox(
      heightFactor: 0.85,
      child: PageBody(
        maxWidth: 560,
        children: [
          Text(s('demoPanel'), style: Theme.of(context).textTheme.headlineSmall),
          Notice(s('demoHint')),
          for (final step in DemoStep.values)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: OutlinedButton(
                key: Key('demo-${step.name}'),
                onPressed: () => Navigator.pop(context, step),
                child: Text(s('demo_${step.name}'), textAlign: TextAlign.center),
              ),
            ),
          TextButton(onPressed: () => Navigator.pop(context), child: Text(s('close'))),
        ],
      ),
    ),
  );
  if (step == null || !context.mounted) return;

  // Demo data must never silently replace or pollute a real profile.
  final repo = model.controller.repo;
  if (step == DemoStep.reset || !repo.settings.demoMode) {
    if (!await confirmDialog(context, s('demoResetConfirm'))) return;
    await model.controller.loadDemo();
    await model.update(() {});
    if (step == DemoStep.reset) return;
  }
  await model.controller.runDemo(step);
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${model.s('demoDone')}: ${model.s('demo_${step.name}')}'),
        duration: const Duration(seconds: 2),
      ),
    );
  }
}
