import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/config/drift/app_database.dart';
import 'package:nutrilens/core/constants/score_constants.dart';
import 'package:nutrilens/core/services/hp_score_calculator.dart';
import 'package:nutrilens/core/services/product_score_enricher.dart';
import 'package:nutrilens/features/product/domain/entities/nutriments_entity.dart';
import 'package:nutrilens/features/product/domain/entities/product_entity.dart';

void main() {
  late AppDatabase db;
  late ProductScoreEnricher enricher;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    enricher = ProductScoreEnricher(HpScoreCalculator(db));
  });

  tearDown(() async {
    await db.close();
  });

  test(
    'calculates a fresh HP score when a complete product has no score',
    () async {
      const product = ProductEntity(
        barcode: '8690000000001',
        productName: 'Saralle',
        brands: 'Sarelle',
        ingredientsText: 'Findik, seker, kakao, sut tozu',
        nutriments: NutrimentsEntity(
          energyKcal: 540,
          fat: 32,
          saturatedFat: 8,
          carbohydrates: 56,
          sugars: 52,
          proteins: 6,
          salt: 0.2,
        ),
      );

      final enriched = await enricher.ensureFreshScore(product);

      expect(enriched.hpScore, isNotNull);
      expect(enriched.hpScore, isNot(product.hpScore));
      expect(enriched.hpScoreVersion, ScoreConstants.hpScoreAlgorithmVersion);
    },
  );

  test('a missing brand does not cost the product its score', () async {
    const product = ProductEntity(
      barcode: '8690000000002',
      ingredientsText: 'yulaf',
      nutriments: NutrimentsEntity(energyKcal: 380),
    );
    expect((await enricher.ensureFreshScore(product)).hpScore, isNotNull);
  });

  // 57 of the 603 community rows (2026-12-23) have no ingredient list but do
  // carry a stored score, which was therefore blind to every additive.
  test('drops a stored score that never saw an ingredient list', () async {
    for (final ingredients in [null, '  ']) {
      final product = ProductEntity(
        barcode: '8690000000003',
        productName: 'Gofret',
        brands: 'Marka',
        ingredientsText: ingredients,
        nutriments: const NutrimentsEntity(energyKcal: 520),
        hpScore: 88,
      );
      final enriched = await enricher.ensureFreshScore(product);
      expect(enriched.calculatedHpScore, isNull);
      expect(enriched.productName, 'Gofret');
      expect(enriched.nutriments, product.nutriments);
    }
  });
}
