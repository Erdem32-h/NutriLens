import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/core/services/personal_fit_calculator.dart';
import 'package:nutrilens/features/meals/domain/entities/meal_entry_entity.dart';
import 'package:nutrilens/features/meals/domain/weekly_nutrition_summary.dart';
import 'package:nutrilens/features/product/domain/entities/nutriments_entity.dart';

MealEntryEntity _meal({
  required String id,
  required String name,
  required DateTime at,
  double cal = 500,
  double? protein,
  double? fiber,
  double? sugar,
  double? hp,
}) => MealEntryEntity(
  id: id,
  userId: 'guest',
  mealName: name,
  mealType: MealType.lunch,
  capturedAt: at,
  calories: cal,
  hpScore: hp,
  nutriments: NutrimentsEntity(proteins: protein, fiber: fiber, sugars: sugar),
);

void main() {
  final now = DateTime(2026, 12, 12, 14);

  group('WeeklyNutritionSummary.compute', () {
    test('returns null when no meals exist in last 7 days', () {
      final oldMeal = _meal(
        id: '1',
        name: 'Eski Öğün',
        at: DateTime(2026, 12, 1),
      );
      expect(WeeklyNutritionSummary.compute([oldMeal], now: now), isNull);
    });

    test('marks summary as sparse when fewer than 3 days are logged', () {
      final meals = [
        _meal(
          id: '1',
          name: 'Kahvaltı',
          at: DateTime(2026, 12, 11, 9),
          protein: 20,
          fiber: 5,
          sugar: 12,
        ),
        _meal(
          id: '2',
          name: 'Tatlı',
          at: DateTime(2026, 12, 12, 13),
          protein: 10,
          fiber: 2,
          sugar: 30,
        ),
      ];

      final summary = WeeklyNutritionSummary.compute(
        meals,
        now: now,
        priorities: {FitCriterion.highFiber},
      );
      expect(summary, isNotNull);
      expect(summary!.loggedDays, 2);
      expect(summary.isSparse, isTrue);
      expect(summary.topSugarMealName, 'Tatlı');
      expect(summary.insights, contains(WeeklyInsightKind.lowFiber));
    });

    test(
      'computes multi-day averages and flags lowFiber/highSugar when >=3 days',
      () {
        final meals = [
          _meal(
            id: '1',
            name: 'A',
            at: DateTime(2026, 12, 10, 12),
            protein: 60,
            fiber: 8,
            sugar: 40,
          ),
          _meal(
            id: '2',
            name: 'B',
            at: DateTime(2026, 12, 11, 12),
            protein: 60,
            fiber: 10,
            sugar: 45,
          ),
          _meal(
            id: '3',
            name: 'C',
            at: DateTime(2026, 12, 12, 12),
            protein: 60,
            fiber: 9,
            sugar: 50,
          ),
        ];

        final summary = WeeklyNutritionSummary.compute(meals, now: now);
        expect(summary, isNotNull);
        expect(summary!.isSparse, isFalse);
        expect(summary.avgDailyProtein, closeTo(60, 0.01));
        expect(summary.avgDailyFiber, closeTo(9, 0.01));
        expect(summary.avgDailySugar, closeTo(45, 0.01));
        expect(
          summary.insights,
          containsAll([
            WeeklyInsightKind.lowFiber,
            WeeklyInsightKind.highSugar,
          ]),
        );
      },
    );
  });
}
