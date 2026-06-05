import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/supabase.dart';
import '../models/appointment.dart';
import '../models/body_metric.dart';
import '../models/brief.dart';
import '../models/one_pager.dart';
import '../models/pregnancy.dart';

/// Gravidez ativa do usuário (a primeira a que ele pertence via pregnancy_members).
class PregnancyRepository {
  Future<Pregnancy?> active() async {
    final rows = await supabase
        .from('pregnancy')
        .select('id, baby_name, dum, dpp')
        .limit(1);
    if (rows.isEmpty) return null;
    return Pregnancy.fromJson(rows.first);
  }

  /// Cria a gravidez no onboarding e vincula o usuário como membro.
  Future<Pregnancy> create({
    required String babyName,
    DateTime? dum,
    DateTime? dpp,
  }) async {
    final inserted = await supabase
        .from('pregnancy')
        .insert({
          'baby_name': babyName,
          'dum': dum?.toIso8601String().substring(0, 10),
          'dpp': dpp?.toIso8601String().substring(0, 10),
        })
        .select()
        .single();
    final pregnancy = Pregnancy.fromJson(inserted);
    await supabase.from('pregnancy_members').insert({
      'pregnancy_id': pregnancy.id,
      'user_id': currentUser!.id,
    });
    return pregnancy;
  }
}

class BodyMetricsRepository {
  /// Métricas dos últimos [days] dias, ordenadas por data.
  Future<List<BodyMetric>> recent({int days = 14}) async {
    final since = DateTime.now()
        .subtract(Duration(days: days))
        .toIso8601String()
        .substring(0, 10);
    final rows = await supabase
        .from('body_metrics')
        .select()
        .gte('date', since)
        .order('date');
    return rows.map<BodyMetric>(BodyMetric.fromJson).toList();
  }

  Future<void> addManual({
    required MetricType type,
    required double value,
    DateTime? date,
  }) async {
    final metric = BodyMetric(
      id: '',
      date: date ?? DateTime.now(),
      type: type,
      value: value,
      source: 'manual',
    );
    await supabase.from('body_metrics').insert(metric.toInsert(currentUser!.id));
  }
}

class BriefRepository {
  Future<List<Brief>> list() async {
    final rows = await supabase
        .from('briefs')
        .select()
        .order('sunday_date', ascending: false);
    return rows.map<Brief>(Brief.fromJson).toList();
  }

  Future<void> markRead(String id) async {
    await supabase.from('briefs').update({'read': true}).eq('id', id);
  }
}

class AppointmentRepository {
  Future<List<Appointment>> upcoming() async {
    final rows =
        await supabase.from('appointments').select().order('when');
    return rows.map<Appointment>(Appointment.fromJson).toList();
  }

  Future<void> add(Appointment a, String pregnancyId) async {
    await supabase.from('appointments').insert(a.toInsert(pregnancyId));
  }
}

class OnePagerRepository {
  /// Chama a Edge Function que gera o resumo por IA e retorna o registro salvo.
  Future<OnePager> generate({String? appointmentId}) async {
    final res = await supabase.functions.invoke(
      'generate-one-pager',
      body: {'appointment_id': appointmentId},
    );
    return OnePager.fromJson(res.data as Map<String, dynamic>);
  }

  Future<List<OnePager>> list() async {
    final rows = await supabase
        .from('one_pagers')
        .select()
        .order('generated_at', ascending: false);
    return rows.map<OnePager>(OnePager.fromJson).toList();
  }
}

// ---- Providers ----
final pregnancyRepoProvider = Provider((_) => PregnancyRepository());
final bodyMetricsRepoProvider = Provider((_) => BodyMetricsRepository());
final briefRepoProvider = Provider((_) => BriefRepository());
final appointmentRepoProvider = Provider((_) => AppointmentRepository());
final onePagerRepoProvider = Provider((_) => OnePagerRepository());

/// Gravidez ativa (recarregável após o onboarding).
final activePregnancyProvider = FutureProvider<Pregnancy?>((ref) async {
  return ref.read(pregnancyRepoProvider).active();
});

final recentMetricsProvider = FutureProvider<List<BodyMetric>>((ref) async {
  return ref.read(bodyMetricsRepoProvider).recent();
});

final briefsProvider = FutureProvider<List<Brief>>((ref) async {
  return ref.read(briefRepoProvider).list();
});

final appointmentsProvider = FutureProvider<List<Appointment>>((ref) async {
  return ref.read(appointmentRepoProvider).upcoming();
});
