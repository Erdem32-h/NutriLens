import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/core/services/alternative_ranker.dart';
import 'package:nutrilens/core/services/personal_fit_calculator.dart';
import 'package:nutrilens/features/product/domain/entities/nutriments_entity.dart';
import 'package:nutrilens/features/product/domain/entities/product_entity.dart';

ProductEntity _product({
  required String barcode,
  required double hpScore,
  String? category = 'cikolata',
  String? ingredients,
  double? sugars,
  double? fiber,
  double? proteins,
  List<String> additives = const [],
}) {
  return ProductEntity(
    barcode: barcode,
    productName: 'Product $barcode',
    category: category,
    ingredientsText: ingredients,
    additivesTags: additives,
    hpScore: hpScore,
    nutriments: NutrimentsEntity(
      sugars: sugars,
      fiber: fiber,
      proteins: proteins,
    ),
  );
}

void main() {
  group('AlternativeRanker.rank', () {
    test('excludes candidates with hard allergen conflicts', () {
      final withLactose = _product(
        barcode: '1',
        hpScore: 90,
        ingredients: 'fındık, süt tozu, kakao',
        sugars: 3,
      );
      final lactoseFree = _product(
        barcode: '2',
        hpScore: 70,
        ingredients: 'fındık, hurma, kakao',
        sugars: 4,
      );

      final result = AlternativeRanker.rank(
        candidates: [withLactose, lactoseFree],
        priorities: {FitCriterion.lowSugar},
        activeAllergens: ['lactose'],
      );

      expect(result.map((r) => r.product.barcode), ['2']);
    });

    test('ranks higher personal fit ahead of higher HP score', () {
      final highHpHighSugar = _product(
        barcode: 'high_hp',
        hpScore: 85,
        sugars: 25,
      );
      final midHpLowSugar = _product(
        barcode: 'low_sugar',
        hpScore: 68,
        sugars: 3,
      );

      final result = AlternativeRanker.rank(
        candidates: [highHpHighSugar, midHpLowSugar],
        priorities: {FitCriterion.lowSugar},
      );

      expect(result.map((r) => r.product.barcode), ['low_sugar', 'high_hp']);
      expect(result.first.fit.score, 100);
      expect(result.first.highlightReason?.criterion, FitCriterion.lowSugar);
    });

    test('tie-breaks equal personal fit scores by HP score descending', () {
      final lowerHp = _product(barcode: 'a', hpScore: 60, sugars: 2);
      final higherHp = _product(barcode: 'b', hpScore: 82, sugars: 4);

      final result = AlternativeRanker.rank(
        candidates: [lowerHp, higherHp],
        priorities: {FitCriterion.lowSugar},
      );

      expect(result.map((r) => r.product.barcode), ['b', 'a']);
    });

    test(
      'without priorities preserves HP score order while filtering conflicts',
      () {
        final p1 = _product(barcode: '1', hpScore: 55, ingredients: 'su');
        final p2 = _product(barcode: '2', hpScore: 80, ingredients: 'su');
        final p3 = _product(
          barcode: '3',
          hpScore: 95,
          ingredients: 'buğday unu, gluten',
        );

        final result = AlternativeRanker.rank(
          candidates: [p1, p2, p3],
          priorities: const {},
          activeAllergens: ['gluten'],
        );

        expect(result.map((r) => r.product.barcode), ['2', '1']);
        expect(result.first.fit.score, isNull);
      },
    );

    test(
      'puts candidates with missing nutrition data below scored ones and caps at limit',
      () {
        final candidates = [
          _product(barcode: 'missing', hpScore: 95),
          _product(barcode: 's1', hpScore: 60, sugars: 4),
          _product(barcode: 's2', hpScore: 70, sugars: 4),
          _product(barcode: 's3', hpScore: 80, sugars: 4),
        ];

        final result = AlternativeRanker.rank(
          candidates: candidates,
          priorities: {FitCriterion.lowSugar},
          limit: 3,
        );

        expect(result.map((r) => r.product.barcode), ['s3', 's2', 's1']);
      },
    );
  });
}
