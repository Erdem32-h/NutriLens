import '../../water/domain/water_day.dart' show waterDayKey;
import '../../weight/domain/weight_entry.dart';
import 'entities/meal_entry_entity.dart';

enum ReportNutrient {
  calories,
  protein,
  carbohydrate,
  fat,
  fiber,
  sugar,
  salt;

  double? of(MealEntryEntity meal) => switch (this) {
    calories => meal.calories,
    protein => meal.nutriments.proteins,
    carbohydrate => meal.nutriments.carbohydrates,
    fat => meal.nutriments.fat,
    fiber => meal.nutriments.fiber,
    sugar => meal.nutriments.sugars,
    salt => meal.nutriments.salt,
  };
}

class ReportAmount {
  /// Null when nothing is known: a dietitian must not read that as zero.
  final double? value;

  /// Part of the data is missing, so the real amount may be higher.
  final bool partial;

  const ReportAmount(this.value, {required this.partial});
}

class DietReportDay {
  final DateTime day;

  /// In time order, never empty.
  final List<MealEntryEntity> meals;

  const DietReportDay(this.day, this.meals);

  ReportAmount amount(ReportNutrient nutrient) {
    final known = meals.map(nutrient.of).nonNulls;
    return ReportAmount(
      known.isEmpty ? null : known.reduce((a, b) => a + b),
      partial: known.length < meals.length,
    );
  }
}

/// One line of the meal list: a day heading when [meal] is null.
typedef DietReportRow = ({DateTime day, MealEntryEntity? meal});

/// What the user logged in a period, for a dietitian. It holds no targets and
/// no advice: judging the numbers is the dietitian's job.
class DietReport {
  /// First and last day, both included.
  final DateTime from;
  final DateTime to;
  final int periodDays;

  /// Only the days with a meal, in order.
  final List<DietReportDay> days;

  const DietReport._(this.from, this.to, this.periodDays, this.days);

  factory DietReport.build(
    Iterable<MealEntryEntity> meals, {
    required DateTime now,
    required int periodDays,
  }) {
    final to = DateTime(now.year, now.month, now.day);
    final from = DateTime(now.year, now.month, now.day - periodDays + 1);
    final end = DateTime(now.year, now.month, now.day + 1);

    final inPeriod =
        meals
            .where(
              (m) => !m.capturedAt.isBefore(from) && m.capturedAt.isBefore(end),
            )
            .toList()
          ..sort((a, b) => a.capturedAt.compareTo(b.capturedAt));
    final byDay = <DateTime, List<MealEntryEntity>>{};
    for (final meal in inPeriod) {
      final at = meal.capturedAt;
      byDay
          .putIfAbsent(DateTime(at.year, at.month, at.day), () => [])
          .add(meal);
    }
    return DietReport._(from, to, periodDays, [
      for (final MapEntry(:key, :value) in byDay.entries)
        DietReportDay(key, value),
    ]);
  }

  int get mealCount => days.fold(0, (total, day) => total + day.meals.length);

  /// Per logged day. Days where the nutrient is unknown are left out.
  ReportAmount average(ReportNutrient nutrient) {
    final amounts = days.map((day) => day.amount(nutrient));
    final known = amounts.map((a) => a.value).nonNulls;
    return ReportAmount(
      known.isEmpty ? null : known.reduce((a, b) => a + b) / known.length,
      partial: amounts.any((a) => a.partial),
    );
  }

  bool get hasPartial => ReportNutrient.values.any((n) => average(n).partial);

  /// The meal list cut into pages of at most [rowsPerPage] (2 or more) rows.
  List<List<DietReportRow>> mealPages(int rowsPerPage) {
    final pages = <List<DietReportRow>>[];
    for (final day in days) {
      final heading = (day: day.day, meal: null);
      // A heading needs room for at least one meal under it.
      if (pages.isEmpty || pages.last.length + 2 > rowsPerPage) pages.add([]);
      pages.last.add(heading);
      for (final meal in day.meals) {
        if (pages.last.length == rowsPerPage) pages.add([heading]);
        pages.last.add((day: day.day, meal: meal));
      }
    }
    return pages;
  }
}

/// Weight at the end of the period minus the weight at its start, or null with
/// fewer than two entries in it. [entries] must be ascending by day.
double? weightChangeIn(DietReport report, List<WeightEntry> entries) {
  final from = waterDayKey(report.from);
  final to = waterDayKey(report.to);
  final inPeriod = entries.where(
    (e) => e.day.compareTo(from) >= 0 && e.day.compareTo(to) <= 0,
  );
  if (inPeriod.length < 2) return null;
  return inPeriod.last.weightKg - inPeriod.first.weightKg;
}
