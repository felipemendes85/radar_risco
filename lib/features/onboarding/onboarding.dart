import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../data/repositories.dart';

/// Configuração inicial: nome do bebê e DUM (ou DPP).
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _babyName = TextEditingController(text: 'Cecília');
  bool _useDum = true; // true: informar DUM | false: informar DPP
  DateTime? _date;
  bool _loading = false;

  final _fmt = DateFormat('dd/MM/yyyy', 'pt_BR');

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 1),
      locale: const Locale('pt', 'BR'),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _finish() async {
    if (_date == null) return;
    setState(() => _loading = true);
    try {
      await ref.read(pregnancyRepoProvider).create(
            babyName: _babyName.text.trim().isEmpty
                ? 'Cecília'
                : _babyName.text.trim(),
            dum: _useDum ? _date : null,
            dpp: _useDum ? null : _date,
          );
      ref.invalidate(activePregnancyProvider);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Erro: $e')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bem-vindo(a)!')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Vamos configurar o acompanhamento',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 24),
            TextField(
              controller: _babyName,
              decoration: const InputDecoration(labelText: 'Nome do bebê'),
            ),
            const SizedBox(height: 24),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: true, label: Text('Sei a DUM')),
                ButtonSegment(value: false, label: Text('Sei a DPP')),
              ],
              selected: {_useDum},
              onSelectionChanged: (s) => setState(() => _useDum = s.first),
            ),
            const SizedBox(height: 8),
            Text(
              _useDum
                  ? 'DUM = data da última menstruação'
                  : 'DPP = data provável do parto',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _pickDate,
              icon: const Icon(Icons.calendar_today),
              label: Text(_date == null
                  ? (_useDum ? 'Escolher DUM' : 'Escolher DPP')
                  : _fmt.format(_date!)),
            ),
            const SizedBox(height: 32),
            FilledButton(
              onPressed: (_date == null || _loading) ? null : _finish,
              child: _loading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Começar'),
            ),
          ],
        ),
      ),
    );
  }
}
