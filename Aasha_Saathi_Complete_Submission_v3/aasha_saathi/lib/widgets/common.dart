import 'package:aasha_saathi/app/app_model.dart';
import 'package:flutter/material.dart';

/// Centred, width-limited scrolling page so desktop layouts are not stretched.
class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.children, this.maxWidth = 760});
  final List<Widget> children;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
    child: Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
      ),
    ),
  );
}

class SectionCard extends StatelessWidget {
  const SectionCard({super.key, this.title, this.icon, required this.children});
  final String? title;
  final IconData? icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null) ...[
            Row(
              children: [
                if (icon != null) ...[Icon(icon, size: 28), const SizedBox(width: 10)],
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(title!, style: Theme.of(context).textTheme.titleLarge),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
          ],
          ...children,
        ],
      ),
    ),
  );
}

/// Status is always shown with an icon and words, never colour alone.
class StatusLabel extends StatelessWidget {
  const StatusLabel({super.key, required this.icon, required this.text, this.color});
  final IconData icon;
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.onSurface;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: c, size: 26),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            text,
            style: TextStyle(color: c, fontSize: 19, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

/// Plain-language problem or limitation message.
class Notice extends StatelessWidget {
  const Notice(this.text, {super.key, this.icon = Icons.info_outline});
  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          border: Border.all(color: scheme.secondary, width: 2),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon),
            const SizedBox(width: 10),
            Expanded(child: Text(text, style: Theme.of(context).textTheme.bodyMedium)),
          ],
        ),
      ),
    );
  }
}

Future<bool> confirmDialog(BuildContext context, String message) async {
  final s = AppScope.of(context).s;
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      content: SingleChildScrollView(
        child: Text(message, style: Theme.of(context).textTheme.titleMedium),
      ),
      actions: [
        OutlinedButton(onPressed: () => Navigator.pop(context, false), child: Text(s('no'))),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(s('yes'))),
      ],
    ),
  );
  return result ?? false;
}
