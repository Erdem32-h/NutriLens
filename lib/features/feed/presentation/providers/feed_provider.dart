import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/session/app_session.dart';
import '../../../activity/presentation/providers/activity_provider.dart';
import '../../../fasting/presentation/providers/fasting_provider.dart';
import '../../../meals/presentation/providers/meal_provider.dart';
import '../../../water/domain/water_day.dart';
import '../../../water/presentation/providers/water_provider.dart';
import '../../domain/feed_item.dart';

/// The last [feedDayCount] days. Rebuilds whenever a meal, the water counter
/// or a fast changes, because it watches the providers those writes invalidate.
final feedProvider = FutureProvider<List<FeedDay>>((ref) async {
  final userId = ref.watch(effectiveUserIdProvider);
  if (userId == null) return const [];
  final waterStore = ref.watch(waterLocalDataSourceProvider);
  // Watched only to rebuild on meal changes: the list stops at 100 rows.
  final mealsChanged = ref.watch(mealsProvider.future);
  final mealStore = ref.watch(mealLocalDataSourceProvider);
  final waterToday = ref.watch(waterTodayProvider.future);
  final activeFast = ref.watch(activeFastProvider.future);
  final fastHistory = ref.watch(fastingHistoryProvider.future);
  // Not awaited: a slow health read must not hold the meals back.
  final workouts = ref.watch(recentHealthProvider).value?.workouts ?? const [];

  final now = DateTime.now();
  final first = DateTime(now.year, now.month, now.day - (feedDayCount - 1));
  await waterToday;
  await mealsChanged;
  final waterDays = await waterStore.getRange(
    userId: userId,
    fromDay: waterDayKey(first),
    toDay: waterDayKey(now),
  );

  return buildFeed(
    now: now,
    meals: await mealStore.getMealsInRange(
      userId: userId,
      from: first,
      to: DateTime(now.year, now.month, now.day + 1),
    ),
    waterDays: waterDays,
    activeFast: await activeFast,
    fastHistory: await fastHistory,
    workouts: workouts,
  );
});
