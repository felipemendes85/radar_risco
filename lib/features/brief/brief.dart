import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../data/repositories.dart';
import '../../models/brief.dart';
import '../../widgets/markdown_lite.dart';

/// Lista dos "Sunday 8am Briefs" recebidos.
class BriefListScreen extends ConsumerWidget {
  const BriefListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final briefsAsync = ref.watch(briefsProvider);
    final fmt = DateFormat("d 'de' MMMM", 'pt_BR');

    return briefsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Erro: $e')),
      data: (briefs) {
        if (briefs.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Text(
                'Ainda não há resumos.\nO primeiro chega no domingo às 8h ☀️',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        return RefreshIndicator(
          onRefresh: () async => ref.invalidate(briefsProvider),
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: briefs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, i) {
              final b = briefs[i];
              return Card(
                child: ListTile(
                  leading: const Text('☀️', style: TextStyle(fontSize: 28)),
                  title: Text('Semana ${b.week}'),
                  subtitle: Text(fmt.format(b.sundayDate)),
                  trailing: b.read
                      ? null
                      : const Icon(Icons.fiber_new, color: Colors.pink),
                  onTap: () {
                    ref.read(briefRepoProvider).markRead(b.id);
                    Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => BriefDetailScreen(brief: b)));
                  },
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class BriefDetailScreen extends StatelessWidget {
  final Brief brief;
  const BriefDetailScreen({super.key, required this.brief});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Semana ${brief.week}')),
      body: MarkdownLite(
        brief.fullMd.isNotEmpty
            ? brief.fullMd
            : '## Baby this week\n\n${brief.babyText}\n\n## Body data\n\n${brief.bodyText}',
      ),
    );
  }
}
