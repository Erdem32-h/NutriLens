import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/core/services/personal_fit_calculator.dart';
import 'package:nutrilens/features/shopping/domain/shopping_category_matcher.dart';
import 'package:nutrilens/features/shopping/domain/shopping_list_summary.dart';

void main() {
  group('ShoppingCategoryMatcher.match', () {
    test(
      'maps common Turkish and English shopping terms to canonical categories',
      () {
        expect(ShoppingCategoryMatcher.match('süt'), 'sut');
        expect(ShoppingCategoryMatcher.match('Laktozsuz Süt'), 'sut');
        expect(ShoppingCategoryMatcher.match('tam buğday ekmek'), 'ekmek');
        expect(ShoppingCategoryMatcher.match('Kaşar Peyniri'), 'peynir');
        expect(ShoppingCategoryMatcher.match('süzme yoğurt'), 'yogurt');
        expect(ShoppingCategoryMatcher.match('zeytinyağı'), 'yag');
        expect(ShoppingCategoryMatcher.match('yulaf'), 'gevrek');
        expect(ShoppingCategoryMatcher.match('maden suyu'), 'gazli_icecek');
        expect(ShoppingCategoryMatcher.match('portakal suyu'), 'meyve_suyu');
        expect(ShoppingCategoryMatcher.match('su'), 'su');
        expect(ShoppingCategoryMatcher.match('milk'), 'sut');
      },
    );

    test('does not falsely match "su" inside "sucuk"', () {
      expect(ShoppingCategoryMatcher.match('sucuk'), 'et_sarkuteri');
    });

    test('returns null for unknown or empty text', () {
      expect(ShoppingCategoryMatcher.match(''), isNull);
      expect(ShoppingCategoryMatcher.match('   '), isNull);
      expect(ShoppingCategoryMatcher.match('diş fırçası'), isNull);
    });
  });

  group('ShoppingListSummary.compute', () {
    test(
      'computes average HP score of barcoded items and counts unsuitable separately',
      () {
        final summary = ShoppingListSummary.compute(const [
          ShoppingSummaryItem(
            checked: false,
            hpScore: 80,
            fitLevel: FitLevel.good,
          ),
          ShoppingSummaryItem(
            checked: true,
            hpScore: 20,
            fitLevel: FitLevel.notSuitable,
          ),
          ShoppingSummaryItem(checked: false),
        ]);

        expect(summary.totalCount, 3);
        expect(summary.checkedCount, 1);
        expect(summary.scoredCount, 2);
        expect(summary.averageHpScore, 50.0);
        expect(summary.unsuitableCount, 1);
      },
    );

    test('returns null averageHpScore when no items have an HP score', () {
      final summary = ShoppingListSummary.compute(const [
        ShoppingSummaryItem(checked: false),
      ]);
      expect(summary.averageHpScore, isNull);
      expect(summary.unsuitableCount, 0);
    });
  });
}
