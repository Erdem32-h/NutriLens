import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/core/services/personal_fit_calculator.dart';
import 'package:nutrilens/features/comparison/domain/product_comparison.dart';
import 'package:nutrilens/features/product/domain/entities/nutriments_entity.dart';
import 'package:nutrilens/features/product/domain/entities/product_entity.dart';

ProductEntity _p(
  String id, {
  double? hp,
  double? sugars,
  double? proteins,
  String? nutri,
  int additives = 0,
}) => ProductEntity(
  barcode: id,
  productName: 'P$id',
  hpScore: hp,
  nutriscoreGrade: nutri,
  additivesTags: List.generate(additives, (i) => 'en:e$i'),
  nutriments: NutrimentsEntity(sugars: sugars, proteins: proteins),
);

void main() {
  group('multiComparisonMetrics', () {
    test(
      'picks single best winner across 3 products for higher & lower metrics',
      () {
        final rows = multiComparisonMetrics([
          _p('1', hp: 50, sugars: 20, proteins: 5, nutri: 'd', additives: 3),
          _p('2', hp: 85, sugars: 4, proteins: 12, nutri: 'a', additives: 0),
          _p('3', hp: 70, sugars: 10, proteins: 8, nutri: 'b', additives: 1),
        ]);

        final hp = rows.firstWhere((r) => r.metric == ComparisonMetric.hpScore);
        expect(hp.displays, ['50', '85', '70']);
        expect(hp.winnerIndices, {1});

        final sugar = rows.firstWhere(
          (r) => r.metric == ComparisonMetric.sugar,
        );
        expect(sugar.displays, ['20', '4', '10']);
        expect(sugar.winnerIndices, {1});

        final nutri = rows.firstWhere(
          (r) => r.metric == ComparisonMetric.nutriScore,
        );
        expect(nutri.displays, ['D', 'A', 'B']);
        expect(nutri.winnerIndices, {1});
      },
    );

    test(
      'highlights tied winners when a third product is worse, none when all tied',
      () {
        final rows = multiComparisonMetrics([
          _p('1', hp: 80, sugars: 5),
          _p('2', hp: 80, sugars: 5),
          _p('3', hp: 40, sugars: 5),
        ]);

        final hp = rows.firstWhere((r) => r.metric == ComparisonMetric.hpScore);
        expect(hp.winnerIndices, {0, 1});

        final sugar = rows.firstWhere(
          (r) => r.metric == ComparisonMetric.sugar,
        );
        expect(sugar.winnerIndices, isEmpty);
      },
    );

    test('returns empty winners when fewer than 2 products have values', () {
      final rows = multiComparisonMetrics([_p('1', hp: 80), _p('2'), _p('3')]);

      final hp = rows.firstWhere((r) => r.metric == ComparisonMetric.hpScore);
      expect(hp.displays, ['80', '—', '—']);
      expect(hp.winnerIndices, isEmpty);
    });
  });

  group('multiPersonalFitRow', () {
    test('returns null when all fits are unknown', () {
      final row = multiPersonalFitRow(const [
        PersonalFit(level: FitLevel.unknown, reasons: []),
        PersonalFit(level: FitLevel.unknown, reasons: []),
        PersonalFit(level: FitLevel.unknown, reasons: []),
      ]);
      expect(row, isNull);
    });

    test('scored products beat notSuitable even when tied with each other', () {
      final row = multiPersonalFitRow(const [
        PersonalFit(
          level: FitLevel.notSuitable,
          reasons: [
            FitReason(filterNameKey: 'filterLactose', signal: FitSignal.red),
          ],
        ),
        PersonalFit(level: FitLevel.caution, score: 50, reasons: []),
        PersonalFit(level: FitLevel.caution, score: 50, reasons: []),
      ]);
      expect(row, isNotNull);
      expect(row!.displays, ['✕', '50', '50']);
      expect(row.winnerIndices, {1, 2});
    });
  });
}
