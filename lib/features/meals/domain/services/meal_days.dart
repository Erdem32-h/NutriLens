import '../entities/meal_entry_entity.dart';

typedef MealDay = ({DateTime date, List<MealEntryEntity> meals});

/// Splits [meals], newest first, into local calendar days, newest first.
List<MealDay> groupMealsByDay(List<MealEntryEntity> meals) {
  final days = <MealDay>[];
  for (final meal in meals) {
    final at = meal.capturedAt;
    final date = DateTime(at.year, at.month, at.day);
    if (days.isEmpty || days.last.date != date) {
      days.add((date: date, meals: []));
    }
    days.last.meals.add(meal);
  }
  return days;
}
