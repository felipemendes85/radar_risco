import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/supabase.dart';
import '../../data/repositories.dart';
import '../../models/body_metric.dart';

/// Aba "Corpo": conectar Garmin e/ou registrar métricas manualmente (fallback
/// enquanto a Garmin Health API não está aprovada).
class WearableScreen extends ConsumerStatefulWidget {
  const WearableScreen({super.key});

  @override
  ConsumerState<WearableScreen> createState() => _WearableScreenState();
}

class _WearableScreenState extends ConsumerState<WearableScreen> {
  MetricType _type = MetricType.weight;
  final _value = TextEditingController();
  bool _saving = false;

  Future<void> _connectGarmin() async {
    try {
      // A Edge Function devolve a URL de autorização OAuth da Garmin.
      final res = await supabase.functions.invoke('garmin-oauth',
          body: {'action': 'authorize'});
      final url = (res.data as Map)['url'] as String?;
      if (url == null) throw Exception('URL não retornada');
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Garmin indisponível (aprovação pendente?): $e')));
      }
    }
  }

  Future<void> _saveManual() async {
    final v = double.tryParse(_value.text.replaceAll(',', '.'));
    if (v == null) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(bodyMetricsRepoProvider)
          .addManual(type: _type, value: v);
      _value.clear();
      ref.invalidate(recentMetricsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Registrado!')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Garmin',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                const Text(
                    'Conecte o relógio para importar sono, FC, HRV e passos automaticamente.'),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _connectGarmin,
                  icon: const Icon(Icons.watch),
                  label: const Text('Conectar Garmin'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Registro manual',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 12),
                DropdownButtonFormField<MetricType>(
                  value: _type,
                  items: MetricType.values
                      .map((t) => DropdownMenuItem(
                          value: t, child: Text(t.label)))
                      .toList(),
                  onChanged: (t) => setState(() => _type = t ?? _type),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _value,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Valor'),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _saving ? null : _saveManual,
                  child: const Text('Salvar'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
