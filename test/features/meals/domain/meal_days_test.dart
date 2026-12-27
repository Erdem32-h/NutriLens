import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/features/meals/domain/entities/meal_entry_entity.dart';
import 'package:nutrilens/features/meals/domain/services/meal_days.dart';
import 'package:nutrilens/features/product/domain/entities/nutriments_entity.dart';

MealEntryEntity _meal(DateTime at) => MealEntryEntity(
  id: '$at',
  userId: 'u',
  mealName: 'Çorba',
  mealType: MealType.lunch,
  capturedAt: at,
  ingredientsText: '',
  nutriments: const NutrimentsEntity(),
  calories: 100,
);

void main() {
  test('gün sınırı gece yarısı, sıra yeniden eskiye', () {
    final days = groupMealsByDay([
      _meal(DateTime(2026, 12, 27, 13, 5)),
      _meal(DateTime(2026, 12, 27)),
      _meal(DateTime(2026, 12, 26, 23, 59)),
    ]);

    expect(
      [for (final d in days) d.date],
      [DateTime(2026, 12, 27), DateTime(2026, 12, 26)],
    );
    expect(days.first.meals, hasLength(2));
  });

  test('öğün yoksa gün yok', () => expect(groupMealsByDay([]), isEmpty));
}
