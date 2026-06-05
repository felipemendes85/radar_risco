import 'package:flutter_test/flutter_test.dart';
import 'package:cice/features/dashboard/pregnancy_math.dart';

void main() {
  group('PregnancyMath', () {
    test('DPP = DUM + 280 dias', () {
      final dum = DateTime(2026, 1, 1);
      final m = PregnancyMath(dum: dum);
      expect(m.dueDate, DateTime(2026, 1, 1).add(const Duration(days: 280)));
    });

    test('deriva DUM a partir da DPP', () {
      final dpp = DateTime(2026, 10, 8);
      final m = PregnancyMath(dpp: dpp);
      expect(m.dueDate, DateTime(2026, 10, 8));
      expect(m.lmp, DateTime(2026, 10, 8).subtract(const Duration(days: 280)));
    });

    test('semana e dia gestacional', () {
      final dum = DateTime(2026, 1, 1);
      final m = PregnancyMath(dum: dum);
      // 70 dias = 10 semanas completas -> está na semana 11, dia 0
      final now = dum.add(const Duration(days: 70));
      expect(m.gestationalDays(now), 70);
      expect(m.gestationalWeek(now), 11);
      expect(m.dayInWeek(now), 0);
    });

    test('dias restantes e progresso', () {
      final dum = DateTime(2026, 1, 1);
      final m = PregnancyMath(dum: dum);
      final now = dum.add(const Duration(days: 140)); // metade
      expect(m.daysRemaining(now), 140);
      expect(m.progress(now), closeTo(0.5, 0.001));
    });

    test('progresso limitado a 1.0 após a DPP', () {
      final m = PregnancyMath(dum: DateTime(2026, 1, 1));
      final now = DateTime(2027, 1, 1);
      expect(m.progress(now), 1.0);
    });

    test('trimestres', () {
      final dum = DateTime(2026, 1, 1);
      final m = PregnancyMath(dum: dum);
      expect(m.trimester(dum.add(const Duration(days: 7 * 8))), 1); // ~sem 9
      expect(m.trimester(dum.add(const Duration(days: 7 * 20))), 2); // ~sem 21
      expect(m.trimester(dum.add(const Duration(days: 7 * 35))), 3); // ~sem 36
    });
  });
}
