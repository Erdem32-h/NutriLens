import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/core/services/calorie_target_calculator.dart';
import 'package:nutrilens/features/meals/domain/entities/meal_entry_entity.dart';
import 'package:nutrilens/features/profile/data/adaptive_calorie_store.dart';
import 'package:nutrilens/features/profile/domain/entities/user_metrics_entity.dart';
import 'package:nutrilens/features/weight/domain/adaptive_calorie_target.dart';
import 'package:nutrilens/features/weight/domain/weight_entry.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final now = DateTime(2026, 12, 13, 12);

  UserMetricsEntity metrics({double? targetKg = 72}) => UserMetricsEntity(
    userId: 'u1',
    sex: BiologicalSex.male,
    birthYear: 1990,
    heightCm: 180,
    weightKg: 80,
    targetWeightKg: targetKg,
    activity: ActivityLevel.light,
    updatedAt: now,
  );

  List<MealEntryEntity> buildMeals(int days, double kcalPerDay) => [
    for (var i = 0; i < days; i++)
      MealEntryEntity(
        id: 'm$i',
        userId: 'u1',
        mealName: 'Meal $i',
        mealType: MealType.lunch,
        capturedAt: now.subtract(Duration(days: i)),
        calories: kcalPerDay,
      ),
  ];

  test('returns null without targetWeight or when underweight goal', () {
    final weights = [
      const WeightEntry(day: '2026-11-20', weightKg: 81),
      const WeightEntry(day: '2026-11-28', weightKg: 80.5),
      const WeightEntry(day: '2026-12-05', weightKg: 80.2),
      const WeightEntry(day: '2026-12-13', weightKg: 80.0),
    ];
    final meals = buildMeals(12, 2000);

    expect(
      computeAdaptiveCalorieSuggestion(
        metrics: metrics(targetKg: null),
        currentTargetKcal: 2000,
        weightEntries: weights,
        recentMeals: meals,
        now: now,
      ),
      isNull,
    );

    // 180 cm, 55 kg -> BMI 16.98 < 18.5
    expect(
      computeAdaptiveCalorieSuggestion(
        metrics: metrics(targetKg: 55),
        currentTargetKcal: 2000,
        weightEntries: weights,
        recentMeals: meals,
        now: now,
      ),
      isNull,
    );
  });

  test('returns null when weight or meal history is insufficient', () {
    expect(
      computeAdaptiveCalorieSuggestion(
        metrics: metrics(),
        currentTargetKcal: 2000,
        weightEntries: const [
          WeightEntry(day: '2026-12-01', weightKg: 80),
          WeightEntry(day: '2026-12-13', weightKg: 80),
        ],
        recentMeals: buildMeals(12, 2000),
        now: now,
      ),
      isNull,
    );

    expect(
      computeAdaptiveCalorieSuggestion(
        metrics: metrics(),
        currentTargetKcal: 2000,
        weightEntries: const [
          WeightEntry(day: '2026-11-20', weightKg: 80),
          WeightEntry(day: '2026-11-28', weightKg: 80),
          WeightEntry(day: '2026-12-05', weightKg: 80),
          WeightEntry(day: '2026-12-13', weightKg: 80),
        ],
        recentMeals: buildMeals(5, 2000),
        now: now,
      ),
      isNull,
    );
  });

  test(
    'suggests lower target (clamped to -200) when weight is flat at 2000 kcal',
    () {
      final weights = const [
        WeightEntry(day: '2026-11-22', weightKg: 80.0),
        WeightEntry(day: '2026-11-29', weightKg: 80.0),
        WeightEntry(day: '2026-12-06', weightKg: 80.0),
        WeightEntry(day: '2026-12-13', weightKg: 80.0),
      ];
      final suggestion = computeAdaptiveCalorieSuggestion(
        metrics: metrics(targetKg: 72),
        currentTargetKcal: 2000,
        weightEntries: weights,
        recentMeals: buildMeals(12, 2000),
        now: now,
      );
      expect(
        computeAdaptiveCalorieSuggestion(
          metrics: metrics(targetKg: 72),
          currentTargetKcal: 2000,
          weightEntries: weights,
          recentMeals: buildMeals(12, 2000),
          now: now,
          healthRestricted: true,
        ),
        isNull,
        reason: 'never adapts calories for a restricted user',
      );

      expect(suggestion, isNotNull);
      expect(suggestion!.suggestedTargetKcal, 1800);
      expect(suggestion.deltaKcal, -200);
      expect(suggestion.avgIntakeKcal, 2000);
    },
  );

  test('bugünün yarım günü ortalamaya katılmaz', () {
    final meals = [
      MealEntryEntity(
        id: 'today',
        userId: 'u1',
        mealName: 'Kahvaltı',
        mealType: MealType.breakfast,
        capturedAt: now,
        calories: 450,
      ),
      ...buildMeals(13, 2000).skip(1),
    ];
    final suggestion = computeAdaptiveCalorieSuggestion(
      metrics: metrics(),
      currentTargetKcal: 2000,
      weightEntries: const [
        WeightEntry(day: '2026-11-22', weightKg: 80),
        WeightEntry(day: '2026-11-29', weightKg: 80),
        WeightEntry(day: '2026-12-06', weightKg: 80),
        WeightEntry(day: '2026-12-13', weightKg: 80),
      ],
      recentMeals: meals,
      now: now,
    );
    expect(suggestion!.avgIntakeKcal, 2000);
  });

  test(
    'AdaptiveCalorieStore tracks apply, cooldown, dismiss, and clear',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final store = AdaptiveCalorieStore(prefs);

      expect(store.adaptedTargetKcal, isNull);
      expect(store.isInCooldown(now), isFalse);

      await store.apply(1850, now);
      expect(store.adaptedTargetKcal, 1850);
      expect(store.isInCooldown(now.add(const Duration(days: 5))), isTrue);
      expect(store.isInCooldown(now.add(const Duration(days: 15))), isFalse);

      await store.clear();
      expect(store.adaptedTargetKcal, isNull);
      expect(store.isInCooldown(now), isFalse);
    },
  );
}
