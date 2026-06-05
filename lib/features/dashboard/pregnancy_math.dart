/// Cálculos da idade gestacional. Puro e testável (sem dependências de UI).
///
/// Regra padrão obstétrica: gravidez de 40 semanas (280 dias) a partir da DUM
/// (data da última menstruação). Se só a DPP for conhecida, a DUM é derivada.
class PregnancyMath {
  /// Duração padrão da gestação em dias (40 semanas).
  static const int fullTermDays = 280;

  final DateTime lmp; // DUM normalizada (sempre presente após o construtor)

  PregnancyMath._(this.lmp);

  /// Cria a partir de DUM e/ou DPP. Pelo menos um é obrigatório.
  factory PregnancyMath({DateTime? dum, DateTime? dpp}) {
    assert(dum != null || dpp != null, 'Informe DUM ou DPP');
    final lmp = dum ?? dpp!.subtract(const Duration(days: fullTermDays));
    return PregnancyMath._(_dateOnly(lmp));
  }

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Data provável do parto.
  DateTime get dueDate => lmp.add(const Duration(days: fullTermDays));

  /// Dias de gestação completos na data [now].
  int gestationalDays([DateTime? now]) {
    final today = _dateOnly(now ?? DateTime.now());
    return today.difference(lmp).inDays;
  }

  /// Semana gestacional (1ª semana = semana 1). Limitada entre 0 e 42.
  int gestationalWeek([DateTime? now]) {
    final w = (gestationalDays(now) ~/ 7) + 1;
    return w.clamp(0, 42);
  }

  /// Dia dentro da semana atual (0 a 6).
  int dayInWeek([DateTime? now]) => gestationalDays(now) % 7;

  /// Dias restantes até a DPP (pode ser negativo se passou).
  int daysRemaining([DateTime? now]) {
    final today = _dateOnly(now ?? DateTime.now());
    return dueDate.difference(today).inDays;
  }

  /// Progresso de 0.0 a 1.0 ao longo das 40 semanas.
  double progress([DateTime? now]) {
    final p = gestationalDays(now) / fullTermDays;
    return p.clamp(0.0, 1.0);
  }

  /// Trimestre (1, 2 ou 3).
  int trimester([DateTime? now]) {
    final w = gestationalWeek(now);
    if (w <= 13) return 1;
    if (w <= 27) return 2;
    return 3;
  }
}
