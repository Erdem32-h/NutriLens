import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/core/services/personal_fit_calculator.dart';
import 'package:nutrilens/features/shopping/domain/shopping_budget_calculator.dart';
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
      expect(summary.totalPriceTry, isNull);
    });

    test('sums positive prices into totalPriceTry', () {
      final summary = ShoppingListSummary.compute(const [
        ShoppingSummaryItem(checked: false, priceTry: 90),
        ShoppingSummaryItem(checked: false, priceTry: 65.5),
        ShoppingSummaryItem(checked: false),
      ]);
      expect(summary.totalPriceTry, closeTo(155.5, 0.001));
    });
  });

  group('ItemBudgetMetrics.compute', () {
    test('computes cost per 10g protein and 10g fiber accurately', () {
      final m = ItemBudgetMetrics.compute(
        priceTry: 90,
        proteinPer100g: 20,
        fiberPer100g: 6,
      );
      expect(m, isNotNull);
      expect(m!.costPer10gProtein, closeTo(45.0, 0.01));
      expect(m.costPer10gFiber, closeTo(150.0, 0.01));
    });

    test(
      'returns null when price is missing or non-positive, and null metric when nutrient is 0',
      () {
        expect(
          ItemBudgetMetrics.compute(priceTry: null, proteinPer100g: 10),
          isNull,
        );
        expect(
          ItemBudgetMetrics.compute(priceTry: 0, proteinPer100g: 10),
          isNull,
        );
        final zeroProt = ItemBudgetMetrics.compute(
          priceTry: 50,
          proteinPer100g: 0,
          fiberPer100g: 5,
        );
        expect(zeroProt!.costPer10gProtein, isNull);
        expect(zeroProt.costPer10gFiber, closeTo(100.0, 0.01));
      },
    );
  });
}
