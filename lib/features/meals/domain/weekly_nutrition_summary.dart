import '../../../core/services/personal_fit_calculator.dart';
import 'entities/meal_entry_entity.dart';

enum WeeklyInsightKind { lowFiber, highSugar, lowProtein, steadyLogging }

/// Deterministic 7-day nutrition summary computed strictly from recorded meals.
///
/// Honest about incomplete data: when fewer than 3 days are logged in the last
/// 7 days, [isSparse] is true so the UI warns that averages reflect only
/// recorded meals rather than full daily intake.
class WeeklyNutritionSummary {
  final int loggedDays;
  final int totalMeals;
  final double avgDailyCalories;
  final double avgDailyProtein;
  final double avgDailyFiber;
  final double avgDailySugar;
  final double? avgHpScore;
  final String? topSugarMealName;
  final List<WeeklyInsightKind> insights;

  const WeeklyNutritionSummary({
    required this.loggedDays,
    required this.totalMeals,
    required this.avgDailyCalories,
    required this.avgDailyProtein,
    required this.avgDailyFiber,
    required this.avgDailySugar,
    this.avgHpScore,
    this.topSugarMealName,
    this.insights = const [],
  });

  bool get isSparse => loggedDays < 3;

  static WeeklyNutritionSummary? compute(
    List<MealEntryEntity> meals, {
    required DateTime now,
    Set<FitCriterion> priorities = const {},
  }) {
    final cutoff = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(const Duration(days: 6));
    final recent = meals.where((m) => !m.capturedAt.isBefore(cutoff)).toList();
    if (recent.isEmpty) return null;

    final days = <String>{};
    var totalCal = 0.0;
    var totalProt = 0.0;
    var totalFiber = 0.0;
    var totalSugar = 0.0;
    var hpSum = 0.0;
    var hpCount = 0;

    String? topSugarName;
    var topSugarVal = 0.0;

    for (final m in recent) {
      final d = m.capturedAt;
      days.add('${d.year}-${d.month}-${d.day}');
      totalCal += m.calories;
      totalProt += m.nutriments.proteins ?? 0;
      totalFiber += m.nutriments.fiber ?? 0;
      final sugar = m.nutriments.sugars ?? 0;
      totalSugar += sugar;
      if (sugar > topSugarVal && sugar >= 5.0) {
        topSugarVal = sugar;
        topSugarName = m.mealName;
      }
      if (m.hpScore != null) {
        hpSum += m.hpScore!;
        hpCount++;
      }
    }

    final dayCount = days.length;
    final avgCal = totalCal / dayCount;
    final avgProt = totalProt / dayCount;
    final avgFiber = totalFiber / dayCount;
    final avgSugar = totalSugar / dayCount;

    final insights = <WeeklyInsightKind>[];
    if (avgFiber < 15 &&
        (priorities.contains(FitCriterion.highFiber) || dayCount >= 3)) {
      insights.add(WeeklyInsightKind.lowFiber);
    }
    if (avgSugar > 35 &&
        (priorities.contains(FitCriterion.lowSugar) || dayCount >= 3)) {
      insights.add(WeeklyInsightKind.highSugar);
    }
    if (avgProt < 45 &&
        (priorities.contains(FitCriterion.highProtein) || dayCount >= 3)) {
      insights.add(WeeklyInsightKind.lowProtein);
    }
    if (insights.isEmpty && dayCount >= 4) {
      insights.add(WeeklyInsightKind.steadyLogging);
    }

    return WeeklyNutritionSummary(
      loggedDays: dayCount,
      totalMeals: recent.length,
      avgDailyCalories: avgCal,
      avgDailyProtein: avgProt,
      avgDailyFiber: avgFiber,
      avgDailySugar: avgSugar,
      avgHpScore: hpCount > 0 ? hpSum / hpCount : null,
      topSugarMealName: topSugarName,
      insights: insights,
    );
  }
}
