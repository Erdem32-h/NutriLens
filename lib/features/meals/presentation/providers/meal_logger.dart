import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/analytics/analytics_event.dart';
import '../../../../core/analytics/analytics_provider.dart';
import '../../../../core/providers/monetization_provider.dart';
import '../../domain/entities/meal_entry_entity.dart';
import 'meal_chart_provider.dart';
import 'meal_provider.dart';

final mealLoggerProvider = Provider<MealLogger>(MealLogger.new);

/// Adds meals to and removes them from the diary, and keeps everything that
/// shows the diary (lists, chart, home-screen widget, cloud copy) in step.
/// Holds the provider's own [Ref], so it is safe to use after the widget that
/// asked for it is gone.
class MealLogger {
  MealLogger(this._ref);

  final Ref _ref;

  /// Uploads still running, by meal id. See [delete].
  final _uploads = <String, Future<void>>{};

  /// Throws when the local write fails; everything after it is best effort.
  Future<void> save(MealEntryEntity meal, {required String source}) async {
    await _ref.read(mealLocalDataSourceProvider).saveMeal(meal);
    // Tracked after the local write, which is the authoritative one: the
    // premium cloud push below must not decide whether this counts as
    // activation.
    _ref
        .read(analyticsServiceProvider)
        .track(FunnelEvents.mealAdded, props: {'source': source});
    // Premium users get a cloud backup; free users stay local-only.
    if (_ref.read(isPremiumProvider)) {
      final upload = _ref.read(mealSyncServiceProvider).pushMeal(meal);
      _uploads[meal.id] = upload;
      unawaited(upload.whenComplete(() => _uploads.remove(meal.id)));
    }
    _refreshDiary(meal.userId);
  }

  Future<void> delete(MealEntryEntity meal) async {
    await _ref.read(mealLocalDataSourceProvider).deleteMeal(meal.id);
    // Premium: also remove the cloud copy (row + photo). Best-effort.
    if (_ref.read(isPremiumProvider)) {
      unawaited(_deleteCloudCopy(meal));
    }
    _refreshDiary(meal.userId);
  }

  /// Undo can come while the meal is still uploading. Deleting first would let
  /// that upload put the row back, and the next sync would return the meal.
  Future<void> _deleteCloudCopy(MealEntryEntity meal) async {
    final sync = _ref.read(mealSyncServiceProvider);
    await _uploads[meal.id];
    await sync.deleteMeal(id: meal.id, userId: meal.userId);
  }

  void _refreshDiary(String userId) {
    _ref.invalidate(mealsProvider);
    _ref.invalidate(calorieChartDataProvider);
    _ref.invalidate(todayCalorieTotalProvider);
    // The home-screen widget shows today's kcal: refresh now instead of
    // waiting for the OS scheduler.
    unawaited(_ref.read(homeWidgetServiceProvider).refresh(userId: userId));
  }
}
