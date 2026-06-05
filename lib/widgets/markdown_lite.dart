import 'package:flutter/material.dart';

/// Render simples de markdown (apenas títulos `#`/`##` e parágrafos), sem
/// dependências externas. Suficiente para briefs e one-pagers gerados por IA.
class MarkdownLite extends StatelessWidget {
  final String data;
  final EdgeInsetsGeometry padding;

  const MarkdownLite(
    this.data, {
    super.key,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final widgets = <Widget>[];

    for (final raw in data.split('\n')) {
      final line = raw.trimRight();
      if (line.isEmpty) {
        widgets.add(const SizedBox(height: 8));
      } else if (line.startsWith('## ')) {
        widgets.add(Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 4),
          child: Text(line.substring(3), style: theme.textTheme.titleMedium),
        ));
      } else if (line.startsWith('# ')) {
        widgets.add(Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 4),
          child: Text(line.substring(2), style: theme.textTheme.titleLarge),
        ));
      } else {
        // remove ênfases simples de markdown
        final clean = line.replaceAll('**', '').replaceAll(RegExp(r'^[-*]\s+'), '• ');
        widgets.add(Text(clean, style: theme.textTheme.bodyMedium));
      }
    }

    return SingleChildScrollView(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: widgets,
      ),
    );
  }
}
