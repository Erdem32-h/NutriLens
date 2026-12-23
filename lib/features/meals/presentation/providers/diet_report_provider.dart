import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/session/app_session.dart';
import '../../domain/diet_report.dart';
import 'meal_provider.dart';

/// The report for the last N days, today included. It asks for the period
/// itself: [mealsProvider] stops at a fixed number of meals, which would drop
/// the oldest days without a word.
final dietReportProvider = FutureProvider.autoDispose.family<DietReport, int>((
  ref,
  periodDays,
) async {
  final now = DateTime.now();
  final userId = ref.watch(effectiveUserIdProvider);
  final meals = userId == null
      ? const <Never>[]
      : await ref
            .watch(mealLocalDataSourceProvider)
            .getMealsInRange(
              userId: userId,
              from: DateTime(now.year, now.month, now.day - periodDays + 1),
              to: DateTime(now.year, now.month, now.day + 1),
            );
  return DietReport.build(meals, now: now, periodDays: periodDays);
});
