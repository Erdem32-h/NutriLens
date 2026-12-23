import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/features/meals/domain/entities/meal_entry_entity.dart';
import 'package:nutrilens/features/meals/domain/services/meal_defaults.dart';
import 'package:nutrilens/features/meals/domain/services/meal_quick_add.dart';
import 'package:nutrilens/features/meals/presentation/meal_display.dart';
import 'package:nutrilens/features/product/domain/entities/nutriments_entity.dart';
import 'package:nutrilens/features/product/domain/entities/product_entity.dart';
import 'package:nutrilens/l10n/generated/app_localizations.dart';
import 'package:nutrilens/l10n/generated/app_localizations_tr.dart';

MealEntryEntity _meal(
  String id,
  String name, {
  String? ingredients,
  MealType type = MealType.breakfast,
}) => MealEntryEntity(
  id: id,
  userId: 'guest',
  mealName: name,
  brand: 'Annem',
  mealType: type,
  capturedAt: DateTime(2026, 12, 20, 8),
  ingredientsText: ingredients,
  nutriments: const NutrimentsEntity(energyKcal: 320, proteins: 18),
  calories: 320,
  hpScore: 74,
  portionGrams: 250,
  photoThumbnailPath: '/tmp/a.jpg',
  syncStatus: 'synced',
  createdAt: DateTime(2026, 12, 20, 8),
  updatedAt: DateTime(2026, 12, 20, 8),
);

void main() {
  final tr = AppLocalizationsTr();
  final noon = DateTime(2026, 12, 23, 12, 30);

  group('quickMealLabel', () {
    test('shows a name the user typed', () {
      expect(quickMealLabel(tr, _meal('1', 'Menemen')), 'Menemen');
    });

    test('describes an unnamed meal by its first ingredients', () {
      final meal = _meal(
        '1',
        'Kahvaltı',
        ingredients: 'yumurta, beyaz peynir, domates, zeytin',
      );
      expect(quickMealLabel(tr, meal), 'yumurta, beyaz peynir, domates');
    });

    test('falls back to the meal type when nothing else is known', () {
      expect(quickMealLabel(tr, _meal('1', 'Breakfast')), 'Kahvaltı');
    });
  });

  test('every language\'s default meal name counts as a default', () {
    for (final locale in AppLocalizations.supportedLocales) {
      final l10n = lookupAppLocalizations(locale);
      for (final type in MealType.values) {
        final name = mealTypeLabel(l10n, type);
        expect(isDefaultMealName(name), isTrue, reason: '$locale $name');
      }
    }
  });

  group('recentDistinctMeals', () {
    List<String> ids(List<MealEntryEntity> meals, {int limit = 6}) =>
        recentDistinctMeals(
          meals,
          labelOf: (m) => quickMealLabel(tr, m),
          limit: limit,
        ).map((m) => m.id).toList();

    test('keeps the newest of meals that read the same', () {
      expect(
        ids([
          _meal('new', 'Menemen'),
          _meal('other', 'Kahvaltı', ingredients: 'yulaf, süt'),
          _meal('old', 'menemen '),
        ]),
        ['new', 'other'],
      );
    });

    test('stops at the limit', () {
      expect(
        ids([for (var i = 0; i < 5; i++) _meal('$i', 'Öğün $i')], limit: 2),
        ['0', '1'],
      );
    });
  });

  group('repeatMeal', () {
    test('is a new unsynced entry for now with the same food', () {
      final copy = repeatMeal(
        _meal('1', 'Menemen', ingredients: 'yumurta'),
        id: '2',
        userId: 'user-1',
        now: noon,
      );

      expect(copy.id, '2');
      expect(copy.userId, 'user-1');
      expect(copy.capturedAt, noon);
      expect(copy.mealType, MealType.lunch);
      expect(copy.mealName, 'Menemen');
      expect(copy.brand, 'Annem');
      expect(copy.ingredientsText, 'yumurta');
      expect(copy.nutriments.proteins, 18);
      expect(copy.calories, 320);
      expect(copy.hpScore, 74);
      expect(copy.portionGrams, 250);
      expect(copy.photoThumbnailPath, '/tmp/a.jpg');
      // A carried-over 'synced' would keep the copy from ever being backed up.
      expect(copy.syncStatus, 'local_only');
      expect(copy.updatedAt, isNull);
    });

    test('an unnamed breakfast repeated at noon is not called breakfast', () {
      final copy = repeatMeal(
        _meal('1', 'Kahvaltı'),
        id: '2',
        userId: 'u',
        now: noon,
      );
      expect(quickMealLabel(tr, copy), tr.mealTypeLunch);
    });
  });

  test('mealFromProduct scales per-100 g values to the eaten amount', () {
    final meal = mealFromProduct(
      const ProductEntity(
        barcode: '869',
        productName: 'Yulaf bar',
        brands: 'Eti',
        ingredientsText: 'yulaf, bal',
        nutriments: NutrimentsEntity(energyKcal: 400, sugars: 20),
        hpScore: 62,
      ),
      amount: 40,
      id: '2',
      userId: 'u',
      now: noon,
    );

    expect(meal.mealName, 'Yulaf bar');
    expect(meal.brand, 'Eti');
    expect(meal.calories, 160);
    expect(meal.nutriments.sugars, 8);
    expect(meal.portionGrams, 40);
    // The score is per 100 g, so the amount must not change it.
    expect(meal.hpScore, 62);
    expect(meal.mealType, MealType.lunch);
  });

  group('mealFromText', () {
    MealEntryEntity build(String text) => mealFromText(
      text,
      type: MealType.breakfast,
      nutriments: const NutrimentsEntity(energyKcal: 210),
      portionGrams: 150,
      hpScore: 80,
      id: '2',
      userId: 'u',
      now: noon,
    );

    test('keeps what the user wrote and the meal they picked', () {
      final meal = build('  2 yumurta,\n1 dilim ekmek ');
      expect(meal.mealName, '2 yumurta, 1 dilim ekmek');
      expect(meal.ingredientsText, '2 yumurta, 1 dilim ekmek');
      expect(meal.mealType, MealType.breakfast);
      expect(meal.capturedAt, noon);
      expect(meal.calories, 210);
      expect(meal.portionGrams, 150);
      expect(meal.hpScore, 80);
    });

    test('shortens a long text for the name only', () {
      final text = List.filled(30, 'elma').join(', ');
      final meal = build(text);
      expect(meal.mealName.length, lessThanOrEqualTo(60));
      expect(meal.mealName, endsWith('…'));
      expect(meal.ingredientsText, text);
    });
  });
}
