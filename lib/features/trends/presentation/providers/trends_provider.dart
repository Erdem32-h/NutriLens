import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/session/app_session.dart';
import '../../../meals/domain/services/calorie_chart_aggregator.dart';
import '../../../meals/presentation/providers/meal_chart_provider.dart';
import '../../../water/domain/water_average.dart';
import '../../../water/domain/water_day.dart';
import '../../../water/presentation/providers/water_provider.dart';

/// The period picked on the trends tab; `end` is exclusive.
final trendsRangeProvider = Provider<({DateTime start, DateTime end})>((ref) {
  // Refreshed on resume, so the range moves on when the day does.
  ref.watch(waterTodayProvider);
  return CalorieChartAggregator.rangeFor(
    ref.watch(caloriePeriodProvider),
    ref.watch(calorieOffsetProvider),
    DateTime.now(),
  );
});

/// Glasses per logged day in the picked period, or null without any.
final periodWaterAverageProvider = FutureProvider<double?>((ref) async {
  final userId = ref.watch(effectiveUserIdProvider);
  final range = ref.watch(trendsRangeProvider);
  // Re-read when a glass is added or taken back.
  ref.watch(waterTodayProvider);
  if (userId == null) return null;
  final end = range.end;
  final days = await ref
      .watch(waterLocalDataSourceProvider)
      .getRange(
        userId: userId,
        fromDay: waterDayKey(range.start),
        toDay: waterDayKey(DateTime(end.year, end.month, end.day - 1)),
      );
  return averageGlasses(days);
});
