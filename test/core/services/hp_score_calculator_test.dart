// HP Score regression + property-based test suite.
//
// Mixes two test styles deliberately:
//
// 1. **Fixed cases** — hand-crafted product fingerprints (Sarelle,
//    Tadelli, olive oil, almond butter, sugarless gum, palm-oil
//    product) with explicit expected gauge ranges. These act as a
//    living spec for the formula and catch accidental regressions
//    after future algorithm bumps (v3 → v4 etc.).
//
// 2. **Invariant cases** — sampled edge/boundary inputs that must always
//    hold no matter future formula changes: score is in [0, 100], the
//    algorithm version is pinned to the current constant, critical
//    ingredients always short-circuit to gauge 5, and so on.
//
// The DB is an in-memory Drift instance with no additives seeded;
// that's intentional — these tests cover formula correctness, not
// the additive lookup table. `_getAdditiveRiskLevel` falls back to
// risk 3 when the e-code isn't in the DB, which keeps the chemical
// load math deterministic.

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/config/drift/app_database.dart';
import 'package:nutrilens/core/constants/score_constants.dart';
import 'package:nutrilens/core/services/hp_score_calculator.dart';
import 'package:nutrilens/features/product/domain/entities/nutriments_entity.dart';

void main() {
  late AppDatabase db;
  late HpScoreCalculator calculator;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    calculator = HpScoreCalculator(db);
  });

  tearDown(() async {
    await db.close();
  });

  // ── Fixed-case fingerprints ──────────────────────────────────────

  group('fixed cases', () {
    test('Sarelle (kakaolu fındık ezmesi) → gauge 3+', () async {
      // Approximate nutrition panel: ~50 g sugar / 7 g satFat per 100g.
      // Has added sugar in ingredients but no palm oil.
      final result = await calculator.calculateFull(
        additivesTags: const ['en:e322'],
        nutriments: const NutrimentsEntity(
          energyKcal: 540,
          sugars: 50,
          saturatedFat: 7,
          fiber: 2,
          proteins: 6,
          salt: 0.05,
        ),
        novaGroup: 4,
        ingredientsText:
            'Şeker, fındık, kakao tozu, ayçiçek yağı, '
            'süt tozu, soya lesitini (E322), vanilin',
      );
      expect(
        result.gaugeLevel,
        greaterThanOrEqualTo(3),
        reason: 'sweet+fatty added-sugar product must score worse than gauge 2',
      );
      expect(result.hpScore, inInclusiveRange(0, 55));
    });

    test('Tadelli (sütlü çikolata) → gauge 3+', () async {
      final result = await calculator.calculateFull(
        additivesTags: const ['en:e322'],
        nutriments: const NutrimentsEntity(
          energyKcal: 550,
          sugars: 45,
          saturatedFat: 15,
          fiber: 2,
          proteins: 7,
        ),
        novaGroup: 4,
        ingredientsText:
            'Şeker, kakao yağı, süt tozu, kakao kitlesi, '
            'lesitin, vanilin',
      );
      expect(result.gaugeLevel, greaterThanOrEqualTo(3));
    });

    test('zeytinyağı (high satFat, no added sugar) → gauge 1', () async {
      final result = await calculator.calculateFull(
        additivesTags: const [],
        nutriments: const NutrimentsEntity(
          energyKcal: 884,
          saturatedFat: 14,
          fat: 100,
        ),
        novaGroup: 2,
        ingredientsText: 'Sızma zeytinyağı',
      );
      expect(
        result.gaugeLevel,
        1,
        reason:
            'olive oil has no added sugar so the sweet-treat penalty '
            'must not trigger despite high satFat',
      );
    });

    test('badem ezmesi sade (no added sugar) → gauge 1-2', () async {
      final result = await calculator.calculateFull(
        additivesTags: const [],
        nutriments: const NutrimentsEntity(
          energyKcal: 614,
          sugars: 4, // natural sugar from almonds
          saturatedFat: 4,
          fiber: 10,
          proteins: 21,
        ),
        novaGroup: 1,
        ingredientsText: '%100 badem',
      );
      expect(result.gaugeLevel, inInclusiveRange(1, 2));
    });

    test('Falım şekersiz sakız scores better than Sarelle', () async {
      // The user's mental model: sugarless gum should not be tied with a
      // sugar/fat-laden hazelnut spread. We assert the *relative*
      // ordering rather than a hard gauge — the absolute score for the
      // gum is sensitive to the additives DB (risk levels), which isn't
      // seeded in this test container.
      final falim = await calculator.calculateFull(
        additivesTags: const ['en:e420', 'en:e421', 'en:e950', 'en:e951'],
        nutriments: const NutrimentsEntity(energyKcal: 100),
        novaGroup: 4,
        ingredientsText:
            'Sakız bazı, sorbitol, mannitol, aspartam, '
            'asesülfam-K, aromalar',
      );
      final sarelle = await calculator.calculateFull(
        additivesTags: const ['en:e322'],
        nutriments: const NutrimentsEntity(
          energyKcal: 540,
          sugars: 50,
          saturatedFat: 7,
          fiber: 2,
          proteins: 6,
        ),
        novaGroup: 4,
        ingredientsText:
            'Şeker, fındık, kakao tozu, ayçiçek yağı, '
            'süt tozu, soya lesitini',
      );
      expect(
        falim.hpScore,
        greaterThan(sarelle.hpScore),
        reason: 'sugarless gum should be ranked above sweet spread',
      );
      expect(falim.gaugeLevel, lessThanOrEqualTo(sarelle.gaugeLevel));
    });

    test('palm yağı içeren ürün → instant gauge 5', () async {
      final result = await calculator.calculateFull(
        additivesTags: const [],
        nutriments: const NutrimentsEntity(energyKcal: 500),
        ingredientsText: 'Buğday unu, palm yağı, şeker',
      );
      expect(result.gaugeLevel, 5);
      expect(result.hpScore, 10.0);
    });

    test('glikoz şurubu critical → instant gauge 5', () async {
      final result = await calculator.calculateFull(
        additivesTags: const [],
        nutriments: const NutrimentsEntity(energyKcal: 400),
        ingredientsText: 'Şeker, glikoz şurubu, aroma',
      );
      expect(result.gaugeLevel, 5);
    });

    test('şeker + buğday unu kombinasyonu (Beypazarı kurusu tipi) → '
        'düşük score', () async {
      final result = await calculator.calculateFull(
        additivesTags: const [],
        nutriments: const NutrimentsEntity(),
        ingredientsText: 'İçindekiler: buğday unu, şeker, maya, tuz',
      );
      expect(result.hpScore, lessThan(75));
      expect(result.gaugeLevel, greaterThan(1));
    });

    test('empty / minimal input → safe default', () async {
      final result = await calculator.calculateFull(
        additivesTags: const [],
        nutriments: const NutrimentsEntity(),
      );
      expect(result.hpScore, inInclusiveRange(0, 100));
      expect(result.isPartial, isFalse);
    });
  });

  // ── Sweet-treat penalty regression (the v3 bump) ──────────────────

  group('sweet-treat penalty (v3)', () {
    test('hasAddedSugar AND sugar≥25 triggers penalty', () async {
      final without = await calculator.calculateFull(
        additivesTags: const [],
        nutriments: const NutrimentsEntity(
          energyKcal: 200,
          sugars: 26,
          saturatedFat: 0,
        ),
        ingredientsText: 'Süt, krema', // no added-sugar keyword
      );
      final withSugarKeyword = await calculator.calculateFull(
        additivesTags: const [],
        nutriments: const NutrimentsEntity(
          energyKcal: 200,
          sugars: 26,
          saturatedFat: 0,
        ),
        ingredientsText: 'Süt, krema, şeker',
      );
      // The "şeker" trigger + sugar≥25 must shave at least the sweet-treat
      // penalty off the score. Allow small float wiggle.
      final delta = without.hpScore - withSugarKeyword.hpScore;
      expect(
        delta,
        greaterThanOrEqualTo(ScoreConstants.sweetTreatPenalty - 0.1),
      );
    });

    test('hasAddedSugar AND satFat≥8 also triggers penalty', () async {
      final without = await calculator.calculateFull(
        additivesTags: const [],
        nutriments: const NutrimentsEntity(
          energyKcal: 300,
          sugars: 5,
          saturatedFat: 10,
        ),
        ingredientsText: 'Süt, tereyağı',
      );
      final withSugar = await calculator.calculateFull(
        additivesTags: const [],
        nutriments: const NutrimentsEntity(
          energyKcal: 300,
          sugars: 5,
          saturatedFat: 10,
        ),
        ingredientsText: 'Süt, tereyağı, şeker',
      );
      expect(
        without.hpScore - withSugar.hpScore,
        greaterThanOrEqualTo(ScoreConstants.sweetTreatPenalty - 0.1),
      );
    });

    test(
      'no added sugar → penalty does NOT trigger even at high values',
      () async {
        // High sugar AND high satFat but no "şeker"/"sugar" in ingredients
        // (purely natural sugars from milk, for example). The sweet-treat
        // gate is `hasAddedSugar`, so this should be untouched by the v3
        // penalty branch.
        final result = await calculator.calculateFull(
          additivesTags: const [],
          nutriments: const NutrimentsEntity(
            energyKcal: 600,
            sugars: 40,
            saturatedFat: 12,
          ),
          ingredientsText: 'Süt, tereyağı, fındık',
        );
        // The risk factor will still hurt the score, but no IQP gets added.
        // We assert that score is HIGHER than the same nutrients WITH
        // "şeker" added.
        final withSugar = await calculator.calculateFull(
          additivesTags: const [],
          nutriments: const NutrimentsEntity(
            energyKcal: 600,
            sugars: 40,
            saturatedFat: 12,
          ),
          ingredientsText: 'Süt, tereyağı, fındık, şeker',
        );
        expect(result.hpScore, greaterThan(withSugar.hpScore));
      },
    );
  });

  // ── Ultra-processed ceiling (v4) ──────────────────────────────────

  group('ultra-processed ceiling (v4)', () {
    // A tomato sauce whose panel is genuinely clean — no added sugar, no fat,
    // little salt — but whose label is a formulation. Scored 89.15 in
    // production, i.e. gauge 1, the same band as plain water.
    const cleanPanel = NutrimentsEntity(
      energyKcal: 30,
      sugars: 4.8,
      saturatedFat: 0,
      salt: 0.5,
      fiber: 1,
      proteins: 1,
    );
    const formulatedLabel =
        'Tomatoes and less than 2% of: sea salt, dehydrated onions, '
        'dehydrated garlic, spices, natural flavorings, sweetener';

    test('a source-supplied NOVA 4 cannot reach gauge 1', () async {
      final result = await calculator.calculateFull(
        additivesTags: const [],
        nutriments: cleanPanel,
        novaGroup: 4,
        ingredientsText: formulatedLabel,
      );
      expect(result.hpScore, lessThanOrEqualTo(54.9));
      expect(result.gaugeLevel, greaterThanOrEqualTo(3));
    });

    test('a derived NOVA 4 caps the score just the same', () async {
      // Same product, except nobody filled in nova_group — which is the case
      // for two thirds of what we see. Without derivation this scores 89.
      final result = await calculator.calculateFull(
        additivesTags: const [],
        nutriments: cleanPanel,
        ingredientsText: formulatedLabel,
      );
      expect(result.hpScore, lessThanOrEqualTo(54.9));
      expect(result.gaugeLevel, greaterThanOrEqualTo(3));
    });

    test('sugar-free gum stops reading as "İyi"', () async {
      // Falim: nothing on the panel at all, which is exactly how it used to
      // earn gauge 2 — on the strength of what it does not contain.
      final result = await calculator.calculateFull(
        additivesTags: const ['en:e171'],
        nutriments: const NutrimentsEntity(
          energyKcal: 0,
          sugars: 0,
          saturatedFat: 0,
          salt: 0,
        ),
        ingredientsText:
            'Kaumasse, Säureregulator (E500), Aromen, Farbstoff (E171), '
            'Süßungsmittel (Acesulfam K)',
      );
      expect(result.gaugeLevel, greaterThanOrEqualTo(3));
    });

    test('processed but not ultra-processed is untouched', () async {
      // Ayran is NOVA 3 and scores 97.75 in production. Capping group 3 would
      // punish yoghurt, tinned fish and cheese, which is why the rule stops
      // at group 4.
      final result = await calculator.calculateFull(
        additivesTags: const [],
        nutriments: const NutrimentsEntity(
          energyKcal: 37,
          sugars: 0.15,
          saturatedFat: 0.9,
          salt: 0.4,
          proteins: 1.5,
        ),
        novaGroup: 3,
        ingredientsText:
            'Yoğurt (pastorize inek sütü, yoğurt mayası), tuz, su.',
      );
      expect(result.gaugeLevel, 1);
    });

    test('the ceiling never lifts a worse score', () async {
      // It is a maximum, not an assignment: a NOVA 4 product already below
      // the cap keeps the score it earned.
      final result = await calculator.calculateFull(
        additivesTags: const ['en:e322'],
        nutriments: const NutrimentsEntity(
          energyKcal: 540,
          sugars: 54,
          saturatedFat: 7.4,
          fiber: 2,
          proteins: 6,
        ),
        novaGroup: 4,
        ingredientsText: 'Şeker, bitkisel yağ, fındık, yağsız süt tozu',
      );
      expect(result.hpScore, lessThan(54.9));
    });

    test('a critical ingredient still beats the ceiling', () async {
      final result = await calculator.calculateFull(
        additivesTags: const [],
        nutriments: cleanPanel,
        novaGroup: 4,
        ingredientsText: 'Buğday unu, palm yağı, şeker, aroma verici',
      );
      expect(result.hpScore, 10.0);
      expect(result.gaugeLevel, 5);
    });
  });

  // ── Algorithm version pin ─────────────────────────────────────────

  group('versioning', () {
    test('current version constant is 4', () {
      // Tripwire: if you bump the version without updating the Supabase
      // trigger and the local-cache invalidation path, history scores will
      // silently disagree across server/client. Bump this expected value in
      // lockstep with the migration — v4 is
      // supabase/migrations/20260826193810_hp_score_v4_nova_ceiling.sql.
      expect(ScoreConstants.hpScoreAlgorithmVersion, 4);
    });
  });

  // ── Sampled invariants ───────────────────────────────────────────

  group('sampled result invariants', () {
    test('score stays in [0, 100] for sampled kcal+sugar values', () async {
      const samples = <({int kcal, int sugars})>[
        (kcal: 0, sugars: 0),
        (kcal: 1, sugars: 0),
        (kcal: 120, sugars: 4),
        (kcal: 250, sugars: 26),
        (kcal: 500, sugars: 50),
        (kcal: 800, sugars: 100),
      ];

      for (final sample in samples) {
        final result = await calculator.calculateFull(
          additivesTags: const [],
          nutriments: NutrimentsEntity(
            energyKcal: sample.kcal.toDouble(),
            sugars: sample.sugars.toDouble(),
          ),
        );
        expect(result.hpScore, inInclusiveRange(0, 100));
        expect(result.gaugeLevel, inInclusiveRange(1, 5));
      }
    });

    test(
      'critical ingredient ALWAYS short-circuits to 10 regardless of other inputs',
      () async {
        const sugarSamples = [0, 1, 10, 25, 50];
        for (final sugars in sugarSamples) {
          final result = await calculator.calculateFull(
            additivesTags: const [],
            nutriments: NutrimentsEntity(
              energyKcal: 100,
              sugars: sugars.toDouble(),
            ),
            ingredientsText: 'Tam buğday unu, palm yağı, vitamin',
          );
          expect(result.hpScore, 10.0);
          expect(result.gaugeLevel, 5);
        }
      },
    );

    test('nova group 1-5 maps to non-null nutri factor', () async {
      for (var novaGroup = 1; novaGroup <= 5; novaGroup++) {
        final result = await calculator.calculateFull(
          additivesTags: const [],
          nutriments: const NutrimentsEntity(fiber: 3, proteins: 5),
          novaGroup: novaGroup,
        );
        expect(result.nutriFactor, isNotNull);
        expect(result.nutriFactor!, inInclusiveRange(0, 100));
      }
    });

    test(
      'sampled additivesTags lists produce chemicalLoad in [0,100]',
      () async {
        const tagSamples = <List<String>>[
          [],
          ['en:e322'],
          ['E330', 'e-471', 'en:e621'],
          ['abc', '123', 'en:not-real'],
        ];

        for (final tags in tagSamples) {
          final result = await calculator.calculateFull(
            additivesTags: tags,
            nutriments: const NutrimentsEntity(),
          );
          expect(result.chemicalLoad, inInclusiveRange(0, 100));
        }
      },
    );
  });

  // ── Pure helpers ──────────────────────────────────────────────────

  group('static helpers', () {
    test('normalizeECode handles common variants', () {
      expect(HpScoreCalculator.normalizeECode('en:e471'), 'E471');
      expect(HpScoreCalculator.normalizeECode('E 471'), 'E471');
      expect(HpScoreCalculator.normalizeECode('e-471'), 'E471');
      expect(HpScoreCalculator.normalizeECode('E471'), 'E471');
      expect(HpScoreCalculator.normalizeECode('E150d'), 'E150d');
    });

    test('extractECodesFromText finds inline codes', () {
      final codes = HpScoreCalculator.extractECodesFromText(
        'Şeker, su, E330, koruyucu (E211), aroma e621',
      );
      expect(codes, containsAll(['E330', 'E211', 'E621']));
    });

    test('extractECodesFromText handles empty/null input', () {
      expect(HpScoreCalculator.extractECodesFromText(null), isEmpty);
      expect(HpScoreCalculator.extractECodesFromText(''), isEmpty);
    });

    test('calculatePartial only fills chemical_load slot', () async {
      final result = await calculator.calculatePartial(
        additivesTags: const ['en:e211', 'en:e330'],
      );
      expect(result.isPartial, isTrue);
      expect(result.riskFactor, isNull);
      expect(result.nutriFactor, isNull);
      expect(result.chemicalLoad, greaterThan(0));
    });
  });

  // ── Meals (photo analysis) ───────────────────────────────────────

  group('calculateMeal', () {
    // Portion totals for 300 g, the way the meal prompt returns them.
    const portion = NutrimentsEntity(
      energyKcal: 600,
      sugars: 24,
      salt: 2.4,
      saturatedFat: 9,
      fiber: 6,
      proteins: 24,
    );

    test('scores the portion per 100 g, like a product label', () async {
      final meal = await calculator.calculateMeal(
        portionNutriments: portion,
        portionGrams: 300,
      );
      final label = await calculator.calculateFull(
        additivesTags: const [],
        nutriments: const NutrimentsEntity(
          energyKcal: 200,
          sugars: 8,
          salt: 0.8,
          saturatedFat: 3,
          fiber: 2,
          proteins: 8,
        ),
      );
      expect(meal.hpScore, closeTo(label.hpScore, 0.001));
    });

    test('a bigger plate of the same food keeps its score', () async {
      final single = await calculator.calculateMeal(
        portionNutriments: portion,
        portionGrams: 300,
      );
      final twice = await calculator.calculateMeal(
        portionNutriments: portion.scaled(2),
        portionGrams: 600,
      );
      expect(twice.hpScore, closeTo(single.hpScore, 0.001));
    });

    test('unknown portion weight scores the values as given', () async {
      final meal = await calculator.calculateMeal(
        portionNutriments: portion,
        portionGrams: 0,
      );
      expect(meal.hpScore, inInclusiveRange(0, 100));
    });
  });
}
