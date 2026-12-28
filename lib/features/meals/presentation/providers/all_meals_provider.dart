import 'package:flutter_riverpod/flutter_riverpod.dart';
// Riverpod 3 moved StateProvider to the legacy library.
import 'package:flutter_riverpod/legacy.dart';

import '../../../../core/session/app_session.dart';
import '../../domain/entities/meal_entry_entity.dart';
import 'meal_provider.dart';

const allMealsPageSize = 100;

/// How many of the newest meals the full list has asked for so far.
final allMealsLimitProvider = StateProvider.autoDispose<int>(
  (ref) => allMealsPageSize,
);

/// The newest [allMealsLimitProvider] meals. Watches [mealsProvider] because
/// every write to the diary invalidates it.
final allMealsProvider = FutureProvider.autoDispose<List<MealEntryEntity>>((
  ref,
) async {
  final userId = ref.watch(effectiveUserIdProvider);
  if (userId == null) return const [];
  final limit = ref.watch(allMealsLimitProvider);
  final store = ref.watch(mealLocalDataSourceProvider);
  await ref.watch(mealsProvider.future);
  return store.getMeals(userId: userId, limit: limit);
});
