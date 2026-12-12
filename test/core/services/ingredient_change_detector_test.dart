import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/core/services/ingredient_change_detector.dart';

ProductSnapshotData _snap({
  String? ingredients = 'su, şeker, kakao, fındık',
  double? sugars = 10.0,
  double? salt = 0.5,
  double? satFat = 2.0,
  List<String> additives = const ['en:e322'],
  List<String> allergens = const ['en:nuts'],
}) {
  return ProductSnapshotData(
    barcode: '8690000000001',
    takenAt: DateTime.utc(2026, 12, 1),
    ingredientsText: ingredients,
    sugars: sugars,
    salt: salt,
    saturatedFat: satFat,
    additivesTags: additives,
    allergensTags: allergens,
  );
}

void main() {
  group('IngredientChangeDetector.detect', () {
    test(
      'returns null when product is unchanged or changes are below floor',
      () {
        final base = _snap();
        final minor = _snap(
          sugars: 11.5, // +1.5g (<2g floor and <20%)
          salt: 0.55, // +0.05g (<0.2g floor)
          satFat: 2.3, // +0.3g (<1g floor)
        );
        expect(
          IngredientChangeDetector.detect(baseline: base, current: minor),
          isNull,
        );
      },
    );

    test('detects new allergen, >=20% nutrient increases, and new E-code', () {
      final base = _snap();
      final changed = _snap(
        sugars: 14.0, // +40% and +4g
        salt: 0.8, // +60% and +0.3g
        satFat: 3.5, // +75% and +1.5g
        additives: const ['en:e322', 'en:e471'],
        allergens: const ['en:nuts', 'en:milk'],
      );

      final report = IngredientChangeDetector.detect(
        baseline: base,
        current: changed,
      );
      expect(report, isNotNull);
      expect(report!.changes.map((c) => c.type).toList(), [
        IngredientChangeType.newAllergen,
        IngredientChangeType.sugarIncreased,
        IngredientChangeType.saltIncreased,
        IngredientChangeType.satFatIncreased,
        IngredientChangeType.newAdditive,
      ]);
      expect(report.changes.first.detail, 'milk');
      expect(report.changes.last.detail, 'E471');
    });

    test(
      'detects substantial ingredients text change via Jaccard similarity',
      () {
        final base = _snap(ingredients: 'tam buğday unu, su, ekşi maya, tuz');
        final changed = _snap(
          ingredients: 'beyaz un, glikoz şurubu, palm yağı, aroma verici, tuz',
        );

        final report = IngredientChangeDetector.detect(
          baseline: base,
          current: changed,
        );
        expect(report, isNotNull);
        expect(
          report!.changes.any(
            (c) => c.type == IngredientChangeType.ingredientsChanged,
          ),
          isTrue,
        );
      },
    );

    test('does not fabricate changes when values are null', () {
      final base = _snap(
        ingredients: null,
        sugars: null,
        salt: null,
        satFat: null,
      );
      final current = _snap(
        ingredients: 'su, şeker',
        sugars: 25.0,
        salt: 2.0,
        satFat: 5.0,
      );
      expect(
        IngredientChangeDetector.detect(baseline: base, current: current),
        isNull,
      );
    });
  });
}
