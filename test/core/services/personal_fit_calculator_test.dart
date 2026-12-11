import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/core/services/personal_fit_calculator.dart';
import 'package:nutrilens/features/product/domain/entities/nutriments_entity.dart';

PersonalFit _eval({
  NutrimentsEntity per100g = const NutrimentsEntity(),
  Set<FitCriterion> priorities = const {},
  String? ingredientsText,
  List<String> additivesTags = const [],
  bool isBeverage = false,
  List<String> allergens = const [],
  List<String> diets = const [],
}) {
  return PersonalFitCalculator.evaluate(
    per100g: per100g,
    priorities: priorities,
    ingredientsText: ingredientsText,
    additivesTags: additivesTags,
    isBeverage: isBeverage,
    activeAllergens: allergens,
    activeDiets: diets,
  );
}

FitSignal? _signalOf(PersonalFit fit, FitCriterion c) =>
    fit.reasons.where((r) => r.criterion == c).firstOrNull?.signal;

void main() {
  group('sert çakışma (alerjen / diyet)', () {
    test('süt alerjisi + "süt tozu" içeriği → notSuitable, puan yok', () {
      final fit = _eval(
        ingredientsText: 'Buğday unu, şeker, süt tozu, tuz',
        allergens: ['lactose'],
        per100g: const NutrimentsEntity(sugars: 2),
        priorities: {FitCriterion.lowSugar},
      );

      expect(fit.level, FitLevel.notSuitable);
      expect(fit.score, isNull);
      expect(fit.reasons.first.filterNameKey, 'filterLactose');
      expect(fit.reasons.first.signal, FitSignal.red);
    });

    test('içerik büyük harfle yazılmış olsa da eşleşir', () {
      final fit = _eval(
        ingredientsText: 'SÜT TOZU, KAKAO',
        allergens: ['lactose'],
      );
      expect(fit.level, FitLevel.notSuitable);
    });

    test('vegan diyet + jelatin → notSuitable', () {
      final fit = _eval(ingredientsText: 'şeker, jelatin', diets: ['vegan']);
      expect(fit.level, FitLevel.notSuitable);
    });

    test('içerik metni yoksa çakışma iddia edilmez', () {
      final fit = _eval(
        allergens: ['lactose'],
        per100g: const NutrimentsEntity(sugars: 2),
        priorities: {FitCriterion.lowSugar},
      );
      expect(fit.level, isNot(FitLevel.notSuitable));
    });

    test('eşleşmeyen alerjen filtresi çakışma üretmez', () {
      final fit = _eval(
        ingredientsText: 'mısır, tuz, ayçiçek yağı',
        allergens: ['lactose', 'peanut'],
      );
      expect(fit.level, isNot(FitLevel.notSuitable));
    });
  });

  group('şeker eşikleri (100 g, katı gıda)', () {
    test('23 g + lowSugar → kırmızı, caution, puan 0', () {
      final fit = _eval(
        per100g: const NutrimentsEntity(sugars: 23),
        priorities: {FitCriterion.lowSugar},
      );
      expect(_signalOf(fit, FitCriterion.lowSugar), FitSignal.red);
      expect(fit.level, FitLevel.caution);
      expect(fit.score, 0);
    });

    test('5.0 g sınırı yeşil', () {
      final fit = _eval(
        per100g: const NutrimentsEntity(sugars: 5.0),
        priorities: {FitCriterion.lowSugar},
      );
      expect(_signalOf(fit, FitCriterion.lowSugar), FitSignal.green);
      expect(fit.level, FitLevel.good);
      expect(fit.score, 100);
    });

    test('22.5 g sarı, 22.6 g kırmızı', () {
      expect(
        _signalOf(
          _eval(
            per100g: const NutrimentsEntity(sugars: 22.5),
            priorities: {FitCriterion.lowSugar},
          ),
          FitCriterion.lowSugar,
        ),
        FitSignal.amber,
      );
      expect(
        _signalOf(
          _eval(
            per100g: const NutrimentsEntity(sugars: 22.6),
            priorities: {FitCriterion.lowSugar},
          ),
          FitCriterion.lowSugar,
        ),
        FitSignal.red,
      );
    });
  });

  group('içecek eşikleri (FSA içecek değerleri)', () {
    test('şeker 12 g/100 ml → kırmızı, 11.25 → sarı, 2.5 → yeşil', () {
      FitSignal? sugar(double v) => _signalOf(
        _eval(
          per100g: NutrimentsEntity(sugars: v),
          priorities: {FitCriterion.lowSugar},
          isBeverage: true,
        ),
        FitCriterion.lowSugar,
      );
      expect(sugar(12), FitSignal.red);
      expect(sugar(11.25), FitSignal.amber);
      expect(sugar(2.5), FitSignal.green);
    });

    test('içecekte lif ve protein önceliği değerlendirilmez', () {
      final fit = _eval(
        per100g: const NutrimentsEntity(fiber: 0, proteins: 0),
        priorities: {FitCriterion.highFiber, FitCriterion.highProtein},
        isBeverage: true,
      );
      expect(fit.level, FitLevel.unknown);
      expect(fit.reasons, isEmpty);
    });
  });

  group('tuz ve doymuş yağ', () {
    test('tuz 0.3 yeşil, 1.5 sarı, 1.6 kırmızı', () {
      FitSignal? salt(double v) => _signalOf(
        _eval(
          per100g: NutrimentsEntity(salt: v),
          priorities: {FitCriterion.lowSalt},
        ),
        FitCriterion.lowSalt,
      );
      expect(salt(0.3), FitSignal.green);
      expect(salt(1.5), FitSignal.amber);
      expect(salt(1.6), FitSignal.red);
    });

    test('doymuş yağ 1.5 yeşil, 5 sarı, 5.1 kırmızı', () {
      FitSignal? sat(double v) => _signalOf(
        _eval(
          per100g: NutrimentsEntity(saturatedFat: v),
          priorities: {FitCriterion.lowSatFat},
        ),
        FitCriterion.lowSatFat,
      );
      expect(sat(1.5), FitSignal.green);
      expect(sat(5), FitSignal.amber);
      expect(sat(5.1), FitSignal.red);
    });
  });

  group('lif ve protein (yüksek olması iyi)', () {
    test('lif 6 yeşil, 3 sarı, 2.9 kırmızı', () {
      FitSignal? fiber(double v) => _signalOf(
        _eval(
          per100g: NutrimentsEntity(fiber: v),
          priorities: {FitCriterion.highFiber},
        ),
        FitCriterion.highFiber,
      );
      expect(fiber(6), FitSignal.green);
      expect(fiber(3), FitSignal.amber);
      expect(fiber(2.9), FitSignal.red);
    });

    test('protein 10 yeşil, 5 sarı, 4.9 kırmızı', () {
      FitSignal? protein(double v) => _signalOf(
        _eval(
          per100g: NutrimentsEntity(proteins: v),
          priorities: {FitCriterion.highProtein},
        ),
        FitCriterion.highProtein,
      );
      expect(protein(10), FitSignal.green);
      expect(protein(5), FitSignal.amber);
      expect(protein(4.9), FitSignal.red);
    });
  });

  group('katkı maddesinden kaçınma', () {
    test('katkı etiketi varsa kırmızı', () {
      final fit = _eval(
        additivesTags: ['en:e330'],
        ingredientsText: 'domates, e330',
        priorities: {FitCriterion.avoidAdditives},
      );
      expect(_signalOf(fit, FitCriterion.avoidAdditives), FitSignal.red);
    });

    test('etiket yok ama içerik biliniyorsa yeşil', () {
      final fit = _eval(
        ingredientsText: 'domates, tuz',
        priorities: {FitCriterion.avoidAdditives},
      );
      expect(_signalOf(fit, FitCriterion.avoidAdditives), FitSignal.green);
    });

    test('ne etiket ne içerik varsa değerlendirilmez', () {
      final fit = _eval(priorities: {FitCriterion.avoidAdditives});
      expect(fit.level, FitLevel.unknown);
    });
  });

  group('birleşik puan ve seviye', () {
    test('öncelik ve filtre yoksa unknown', () {
      final fit = _eval(per100g: const NutrimentsEntity(sugars: 30));
      expect(fit.level, FitLevel.unknown);
      expect(fit.score, isNull);
    });

    test('seçili önceliğin verisi yoksa puana katılmaz', () {
      final fit = _eval(
        per100g: const NutrimentsEntity(sugars: 2),
        priorities: {FitCriterion.lowSugar, FitCriterion.lowSalt},
      );
      expect(fit.reasons, hasLength(1));
      expect(fit.score, 100);
      expect(fit.level, FitLevel.good);
    });

    test('yeşil + sarı → 75, good', () {
      final fit = _eval(
        per100g: const NutrimentsEntity(sugars: 2, salt: 1.0),
        priorities: {FitCriterion.lowSugar, FitCriterion.lowSalt},
      );
      expect(fit.score, 75);
      expect(fit.level, FitLevel.good);
    });

    test('bir kırmızı varsa puan yüksek olsa da caution', () {
      final fit = _eval(
        per100g: const NutrimentsEntity(sugars: 2, salt: 0.1, fiber: 1),
        priorities: {
          FitCriterion.lowSugar,
          FitCriterion.lowSalt,
          FitCriterion.highFiber,
        },
      );
      expect(fit.score, 67);
      expect(fit.level, FitLevel.caution);
    });

    test('sebepler kırmızı → sarı → yeşil sırasında', () {
      final fit = _eval(
        per100g: const NutrimentsEntity(sugars: 2, salt: 1.0, fiber: 1),
        priorities: {
          FitCriterion.lowSugar,
          FitCriterion.lowSalt,
          FitCriterion.highFiber,
        },
      );
      expect(fit.reasons.map((r) => r.signal).toList(), [
        FitSignal.red,
        FitSignal.amber,
        FitSignal.green,
      ]);
    });

    test('sebep ölçülen değeri taşır', () {
      final fit = _eval(
        per100g: const NutrimentsEntity(sugars: 18),
        priorities: {FitCriterion.lowSugar},
      );
      expect(fit.reasons.single.value, 18);
    });
  });
}
