import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../data/repositories.dart';
import '../../models/appointment.dart';
import '../../models/pregnancy.dart';

/// Agenda de consultas/exames/vacinas.
class AppointmentsScreen extends ConsumerWidget {
  final Pregnancy pregnancy;
  const AppointmentsScreen({super.key, required this.pregnancy});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final apptsAsync = ref.watch(appointmentsProvider);
    final fmt = DateFormat("dd/MM/yyyy 'às' HH:mm", 'pt_BR');

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () => _addDialog(context, ref),
        child: const Icon(Icons.add),
      ),
      body: apptsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Erro: $e')),
        data: (appts) {
          if (appts.isEmpty) {
            return const Center(child: Text('Nenhuma consulta agendada.'));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: appts.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, i) {
              final a = appts[i];
              return Card(
                child: ListTile(
                  leading: Icon(_iconFor(a.type)),
                  title: Text(a.doctor ?? a.type),
                  subtitle: Text(
                      '${fmt.format(a.when)}${a.location != null ? '\n${a.location}' : ''}'),
                  isThreeLine: a.location != null,
                ),
              );
            },
          );
        },
      ),
    );
  }

  IconData _iconFor(String type) {
    switch (type) {
      case 'exame':
        return Icons.science;
      case 'vacina':
        return Icons.vaccines;
      default:
        return Icons.medical_services;
    }
  }

  Future<void> _addDialog(BuildContext context, WidgetRef ref) async {
    final doctor = TextEditingController();
    final location = TextEditingController();
    String type = 'consulta';
    DateTime when = DateTime.now().add(const Duration(days: 1));

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Nova consulta'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: type,
                  items: const [
                    DropdownMenuItem(value: 'consulta', child: Text('Consulta')),
                    DropdownMenuItem(value: 'exame', child: Text('Exame')),
                    DropdownMenuItem(value: 'vacina', child: Text('Vacina')),
                  ],
                  onChanged: (v) => setState(() => type = v ?? type),
                ),
                TextField(
                  controller: doctor,
                  decoration: const InputDecoration(labelText: 'Médico/descrição'),
                ),
                TextField(
                  controller: location,
                  decoration: const InputDecoration(labelText: 'Local'),
                ),
                const SizedBox(height: 12),
                TextButton.icon(
                  icon: const Icon(Icons.event),
                  label: Text(DateFormat('dd/MM HH:mm', 'pt_BR').format(when)),
                  onPressed: () async {
                    final d = await showDatePicker(
                      context: ctx,
                      initialDate: when,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 400)),
                    );
                    if (d == null) return;
                    final t = await showTimePicker(
                      context: ctx,
                      initialTime: TimeOfDay.fromDateTime(when),
                    );
                    setState(() => when = DateTime(
                        d.year, d.month, d.day, t?.hour ?? 9, t?.minute ?? 0));
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancelar')),
            FilledButton(
              onPressed: () async {
                await ref.read(appointmentRepoProvider).add(
                      Appointment(
                        id: '',
                        when: when,
                        type: type,
                        doctor: doctor.text.trim().isEmpty
                            ? null
                            : doctor.text.trim(),
                        location: location.text.trim().isEmpty
                            ? null
                            : location.text.trim(),
                      ),
                      pregnancy.id,
                    );
                ref.invalidate(appointmentsProvider);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Salvar'),
            ),
          ],
        ),
      ),
    );
  }
}
