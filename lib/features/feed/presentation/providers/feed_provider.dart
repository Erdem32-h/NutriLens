import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/session/app_session.dart';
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
  final mealsFuture = ref.watch(mealsProvider.future);
  final waterToday = ref.watch(waterTodayProvider.future);
  final activeFast = ref.watch(activeFastProvider.future);
  final fastHistory = ref.watch(fastingHistoryProvider.future);

  final now = DateTime.now();
  await waterToday;
  final waterDays = await waterStore.getRange(
    userId: userId,
    fromDay: waterDayKey(
      DateTime(now.year, now.month, now.day - (feedDayCount - 1)),
    ),
    toDay: waterDayKey(now),
  );

  return buildFeed(
    now: now,
    meals: await mealsFuture,
    waterDays: waterDays,
    activeFast: await activeFast,
    fastHistory: await fastHistory,
  );
});
