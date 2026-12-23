import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/analytics/analytics_event.dart';
import '../../../../core/analytics/analytics_provider.dart';
import '../../../../core/providers/locale_provider.dart';
import '../../../../core/services/notification_service.dart';
import '../../../../core/session/app_session.dart';
import '../../../meals/presentation/providers/meal_provider.dart';
import '../../../product/presentation/providers/product_provider.dart';
import '../../../profile/presentation/providers/user_metrics_provider.dart';
import '../../data/weight_local_datasource.dart';
import '../../data/weight_settings_store.dart';
import '../../domain/adaptive_calorie_target.dart';
import '../../domain/weight_entry.dart';
import '../../domain/weight_progress.dart';

/// Notification text, resolved by the caller from `context.l10n`.
typedef WeightReminderCopy = ({String title, String body});

final weightLocalDataSourceProvider = Provider<WeightLocalDataSource>(
  (ref) => WeightLocalDataSourceImpl(ref.watch(appDatabaseProvider)),
);

final weightSettingsStoreProvider = Provider<WeightSettingsStore>(
  (ref) => WeightSettingsStore(ref.watch(sharedPreferencesProvider)),
);

/// Test seam for "now".
final weightClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

final weightReminderEnabledProvider = Provider<bool>(
  (ref) => ref.watch(weightSettingsStoreProvider).reminderEnabled,
);

/// Ascending by day.
final weightEntriesProvider = FutureProvider<List<WeightEntry>>((ref) async {
  final userId = ref.watch(effectiveUserIdProvider);
  if (userId == null) return const [];
  return ref.watch(weightLocalDataSourceProvider).getAll(userId);
});

/// Single write path for weight data: Drift → invalidate → cloud mirror of
/// the profile weight → reminders. Only the Drift write can fail the call.
class WeightController {
  final Ref _ref;

  WeightController(this._ref);

  WeightLocalDataSource get _ds => _ref.read(weightLocalDataSourceProvider);
  NotificationService get _notifications =>
      _ref.read(notificationServiceProvider);
  String? get _userId => _ref.read(effectiveUserIdProvider);
  DateTime _now() => _ref.read(weightClockProvider)();

  void _invalidate() {
    _ref.invalidate(weightEntriesProvider);
    // The calorie target and the suggested water goal both read this.
    _ref.invalidate(userMetricsProvider);
    _ref.invalidate(adaptiveCalorieSuggestionProvider);
  }

  Future<void> _afterWrite(String userId, WeightReminderCopy copy) async {
    _invalidate();
    unawaited(_mirrorToCloud(userId));
    await rescheduleReminders(copy);
  }

  /// Same best-effort mirror the metrics wizard does: the current weight and
  /// target only, never the history.
  Future<void> _mirrorToCloud(String userId) async {
    try {
      if (!_ref.read(isAuthenticatedProvider)) return;
      final metrics = await _ref
          .read(userMetricsLocalDataSourceProvider)
          .get(userId);
      if (metrics == null) return;
      await _ref.read(userMetricsRemoteDataSourceProvider).upsert(metrics);
    } catch (e) {
      debugPrint('[Weight] remote upsert failed: $e');
    }
  }

  /// [source]: `card` | `screen`.
  Future<void> log(
    double weightKg,
    WeightReminderCopy copy, {
    required String source,
  }) async {
    final userId = _userId;
    if (userId == null) return;
    await _ds.log(userId: userId, now: _now(), weightKg: weightKg);
    _ref
        .read(analyticsServiceProvider)
        .track(FunnelEvents.weightLogged, props: {'source': source});
    await _afterWrite(userId, copy);
  }

  Future<void> edit(
    String day,
    double weightKg,
    WeightReminderCopy copy,
  ) async {
    final userId = _userId;
    if (userId == null) return;
    await _ds.edit(userId: userId, day: day, weightKg: weightKg);
    await _afterWrite(userId, copy);
  }

  Future<void> delete(String day, WeightReminderCopy copy) async {
    final userId = _userId;
    if (userId == null) return;
    await _ds.delete(userId: userId, day: day);
    await _afterWrite(userId, copy);
  }

  /// Null removes the target (maintain weight).
  Future<void> setTarget(double? targetKg, WeightReminderCopy copy) async {
    final userId = _userId;
    if (userId == null) return;
    final metricsDs = _ref.read(userMetricsLocalDataSourceProvider);
    final metrics = await metricsDs.get(userId);
    if (metrics == null) return;
    await metricsDs.save(
      metrics.copyWith(
        targetWeightKg: targetKg,
        clearTargetWeight: targetKg == null,
        updatedAt: _now(),
      ),
    );
    await _ds.recordMetrics(userId: userId, now: _now());
    await _clearAdaptedTarget();
    await _afterWrite(userId, copy);
  }

  /// Called by the metrics wizard right after it saved `user_metrics`.
  Future<void> recordMetrics() async {
    final userId = _userId;
    if (userId == null) return;
    await _ds.recordMetrics(userId: userId, now: _now());
    await _clearAdaptedTarget();
    _invalidate();
  }

  /// A target adapted to the old goal must not override the new one.
  Future<void> _clearAdaptedTarget() async {
    try {
      await _ref.read(adaptiveCalorieStoreProvider)?.clear();
      _ref.invalidate(adaptedCalorieTargetProvider);
    } catch (e) {
      debugPrint('[Weight] adapted target reset failed: $e');
    }
  }

  /// After sign-in moved or dropped the guest's rows: re-reads what the
  /// providers cached for the new owner before the move. Never throws.
  Future<void> onOwnerChanged(WeightReminderCopy copy) async {
    _invalidate();
    await rescheduleReminders(copy);
  }

  /// False only when the OS permission was denied.
  Future<bool> setReminderEnabled(bool enabled, WeightReminderCopy copy) async {
    if (enabled && !await _notifications.requestPermission()) return false;
    await _ref.read(weightSettingsStoreProvider).setReminderEnabled(enabled);
    _ref.invalidate(weightReminderEnabledProvider);
    if (enabled) {
      _ref
          .read(analyticsServiceProvider)
          .track(FunnelEvents.weightReminderEnabled);
    }
    await rescheduleReminders(copy);
    return true;
  }

  Future<void> rescheduleReminders(WeightReminderCopy copy) async {
    try {
      final userId = _userId;
      final enabled = _ref.read(weightSettingsStoreProvider).reminderEnabled;
      final last = userId == null || !enabled
          ? null
          : (await _ds.getAll(userId)).lastOrNull;
      if (last == null) {
        await _notifications.cancelWeightReminders();
        return;
      }
      await _notifications.rescheduleWeightReminders(
        times: weightReminderTimes(now: _now(), lastDay: last.day),
        title: copy.title,
        body: copy.body,
      );
    } catch (e) {
      debugPrint('[Weight] reminder reschedule failed: $e');
    }
  }
}

final weightControllerProvider = Provider<WeightController>(
  WeightController.new,
);

/// autoDispose: reads meals straight from Drift, so it must recompute each
/// time the weight screen opens.
final adaptiveCalorieSuggestionProvider =
    FutureProvider.autoDispose<AdaptiveCalorieSuggestion?>((ref) async {
      final metrics = ref.watch(userMetricsProvider).value;
      final userId = ref.watch(effectiveUserIdProvider);
      if (metrics == null || userId == null) return null;

      final store = ref.watch(adaptiveCalorieStoreProvider);
      final now = ref.watch(weightClockProvider)();
      if (store != null && store.isInCooldown(now)) return null;

      final entries =
          ref.watch(weightEntriesProvider).value ?? const <WeightEntry>[];
      final currentTarget = ref.watch(dailyCalorieTargetProvider);
      final todayStart = DateTime(now.year, now.month, now.day);
      final from = todayStart.subtract(const Duration(days: 13));
      final meals = await ref
          .watch(mealLocalDataSourceProvider)
          .getMealsInRange(
            userId: userId,
            from: from,
            to: todayStart.add(const Duration(days: 1)),
          );

      return computeAdaptiveCalorieSuggestion(
        metrics: metrics,
        currentTargetKcal: currentTarget,
        weightEntries: entries,
        recentMeals: meals,
        now: now,
        healthRestricted: ref.watch(healthRestrictedProvider),
      );
    });
