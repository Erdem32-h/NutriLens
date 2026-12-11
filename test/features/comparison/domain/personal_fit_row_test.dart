import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/core/services/personal_fit_calculator.dart';
import 'package:nutrilens/features/comparison/domain/product_comparison.dart';

const _unknown = PersonalFit(level: FitLevel.unknown, reasons: []);
const _notSuitable = PersonalFit(level: FitLevel.notSuitable, reasons: []);
PersonalFit _scored(int s) => PersonalFit(
  level: s >= 75 ? FitLevel.good : FitLevel.caution,
  score: s,
  reasons: const [],
);

void main() {
  group('personalFitRow', () {
    test('iki taraf da değerlendirilemediyse satır yok', () {
      expect(personalFitRow(_unknown, _unknown), isNull);
    });

    test('yüksek puan kazanır', () {
      final row = personalFitRow(_scored(75), _scored(50))!;
      expect(row.metric, ComparisonMetric.personalFit);
      expect(row.displayA, '75');
      expect(row.displayB, '50');
      expect(row.betterSide, BetterSide.a);
    });

    test('eşit puanda kazanan yok', () {
      expect(
        personalFitRow(_scored(60), _scored(60))!.betterSide,
        BetterSide.none,
      );
    });

    test('uygun olmayan taraf ✕, puanlı taraf kazanır', () {
      final row = personalFitRow(_notSuitable, _scored(10))!;
      expect(row.displayA, '✕');
      expect(row.displayB, '10');
      expect(row.betterSide, BetterSide.b);
    });

    test('uygun değil vs bilinmiyor: kazanan iddia edilmez', () {
      final row = personalFitRow(_notSuitable, _unknown)!;
      expect(row.displayA, '✕');
      expect(row.displayB, '—');
      expect(row.betterSide, BetterSide.none);
    });

    test('ikisi de uygun değilse kazanan yok', () {
      final row = personalFitRow(_notSuitable, _notSuitable)!;
      expect(row.displayA, '✕');
      expect(row.displayB, '✕');
      expect(row.betterSide, BetterSide.none);
    });
  });
}
