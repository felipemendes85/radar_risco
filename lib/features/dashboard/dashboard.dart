import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../data/repositories.dart';
import '../../models/body_metric.dart';
import '../../models/pregnancy.dart';
import 'baby_sizes.dart';
import 'pregnancy_math.dart';

/// Comparação "últimos 7 dias vs 7 anteriores" para uma métrica.
class SevenVsSeven {
  final MetricType type;
  final double? last7;
  final double? prior7;

  const SevenVsSeven(this.type, this.last7, this.prior7);

  double? get deltaPct {
    if (last7 == null || prior7 == null || prior7 == 0) return null;
    return (last7! - prior7!) / prior7! * 100;
  }
}

/// Agrupa as métricas em médias dos últimos 7 e dos 7 anteriores.
List<SevenVsSeven> computeSevenVsSeven(List<BodyMetric> metrics,
    [DateTime? now]) {
  final today = now ?? DateTime.now();
  final last7Start = today.subtract(const Duration(days: 7));
  final prior7Start = today.subtract(const Duration(days: 14));

  final result = <SevenVsSeven>[];
  for (final type in MetricType.values) {
    final ofType = metrics.where((m) => m.type == type);
    final last = ofType.where((m) => m.date.isAfter(last7Start));
    final prior = ofType
        .where((m) => m.date.isAfter(prior7Start) && !m.date.isAfter(last7Start));
    double? avg(Iterable<BodyMetric> xs) {
      if (xs.isEmpty) return null;
      return xs.map((e) => e.value).reduce((a, b) => a + b) / xs.length;
    }

    final l = avg(last);
    final p = avg(prior);
    if (l != null || p != null) result.add(SevenVsSeven(type, l, p));
  }
  return result;
}

class DashboardScreen extends ConsumerWidget {
  final Pregnancy pregnancy;
  const DashboardScreen({super.key, required this.pregnancy});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final math = PregnancyMath(dum: pregnancy.dum, dpp: pregnancy.dpp);
    final week = math.gestationalWeek();
    final day = math.dayInWeek();
    final size = babySizeForWeek(week);
    final fmt = DateFormat('dd/MM/yyyy', 'pt_BR');

    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(recentMetricsProvider),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _ProgressCard(math: math, week: week, day: day),
          const SizedBox(height: 16),
          _BabyCard(week: week, size: size, babyName: pregnancy.babyName),
          const SizedBox(height: 16),
          Text('Data provável do parto: ${fmt.format(math.dueDate)}',
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center),
          const SizedBox(height: 16),
          const _BodyDataSection(),
        ],
      ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  final PregnancyMath math;
  final int week;
  final int day;
  const _ProgressCard(
      {required this.math, required this.week, required this.day});

  @override
  Widget build(BuildContext context) {
    final remaining = math.daysRemaining();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text('Semana $week  •  dia $day',
                style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 4),
            Text('${math.trimester()}º trimestre',
                style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: math.progress(),
                minHeight: 12,
              ),
            ),
            const SizedBox(height: 8),
            Text('$week de 40 semanas',
                style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 8),
            Text(
              remaining >= 0
                  ? 'Faltam $remaining dias para conhecer a Cice 💕'
                  : 'A Cice já passou da data prevista 💕',
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _BabyCard extends StatelessWidget {
  final int week;
  final BabySize size;
  final String babyName;
  const _BabyCard(
      {required this.week, required this.size, required this.babyName});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Text(size.emoji, style: const TextStyle(fontSize: 48)),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('$babyName esta semana',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text('Do tamanho de ${size.fruit} (${size.approx})'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BodyDataSection extends ConsumerWidget {
  const _BodyDataSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final metricsAsync = ref.watch(recentMetricsProvider);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Body data — últimos 7 vs 7 anteriores',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            metricsAsync.when(
              loading: () => const Center(
                  child: Padding(
                      padding: EdgeInsets.all(16),
                      child: CircularProgressIndicator())),
              error: (e, _) => Text('Erro ao carregar: $e'),
              data: (metrics) {
                final rows = computeSevenVsSeven(metrics);
                if (rows.isEmpty) {
                  return const Text(
                      'Sem dados ainda. Conecte o Garmin ou registre na aba Corpo.');
                }
                return Column(
                  children: rows.map(_MetricRow.new).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricRow extends StatelessWidget {
  final SevenVsSeven data;
  const _MetricRow(this.data);

  @override
  Widget build(BuildContext context) {
    final delta = data.deltaPct;
    final up = (delta ?? 0) >= 0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(flex: 3, child: Text(data.type.label)),
          Expanded(
            flex: 2,
            child: Text(
              data.last7?.toStringAsFixed(1) ?? '—',
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 72,
            child: delta == null
                ? const Text('—', textAlign: TextAlign.end)
                : Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Icon(up ? Icons.arrow_upward : Icons.arrow_downward,
                          size: 14,
                          color: up ? Colors.green : Colors.redAccent),
                      Text('${delta.abs().toStringAsFixed(0)}%'),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
