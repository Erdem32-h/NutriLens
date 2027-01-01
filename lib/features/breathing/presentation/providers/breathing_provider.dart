import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../../../core/analytics/analytics_event.dart';
import '../../../../core/analytics/analytics_provider.dart';
import '../../../../core/providers/locale_provider.dart';
import '../../../../core/services/notification_service.dart';
import '../../../../core/session/app_session.dart';
import '../../../product/presentation/providers/product_provider.dart';
import '../../../water/domain/water_day.dart' show waterDayKey;
import '../../data/breathing_local_datasource.dart';
import '../../data/breathing_settings_store.dart';
import '../../domain/breathing_method.dart';
import '../../domain/breathing_reminder_schedule.dart';

/// Notification text, resolved by the caller from `context.l10n`.
typedef BreathingReminderCopy = ({String title, String body});

typedef BreathingSettings = ({
  int goal,
  BreathingMethod method,
  bool easy,
  bool reminderEnabled,
  int reminderMinute,
});

final breathingLocalDataSourceProvider = Provider<BreathingLocalDataSource>(
  (ref) => BreathingLocalDataSource(ref.watch(appDatabaseProvider)),
);

final breathingSettingsStoreProvider = Provider<BreathingSettingsStore>(
  (ref) => BreathingSettingsStore(ref.watch(sharedPreferencesProvider)),
);

/// Test seam for "now".
final breathingClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

/// Keeps the screen on during a set. A seam, since it needs the platform.
final keepAwakeProvider = Provider<Future<void> Function(bool on)>(
  (ref) =>
      (on) => WakelockPlus.toggle(enable: on),
);

/// Re-read from the store after every write (see [BreathingController]).
final breathingSettingsProvider = Provider<BreathingSettings>((ref) {
  final store = ref.watch(breathingSettingsStoreProvider);
  return (
    goal: store.goal,
    method: store.method,
    easy: store.easy,
    reminderEnabled: store.reminderEnabled,
    reminderMinute: store.reminderMinute,
  );
});

/// Sets completed today.
final breathingTodayProvider = FutureProvider<int>((ref) async {
  final userId = ref.watch(effectiveUserIdProvider);
  final day = waterDayKey(ref.watch(breathingClockProvider)());
  if (userId == null) return 0;
  return ref.watch(breathingLocalDataSourceProvider).setsOn(userId, day);
});

/// Single write path for breathing: store → invalidate → analytics →
/// reminders. Reminder failures never fail the write.
class BreathingController {
  final Ref _ref;

  BreathingController(this._ref);

  BreathingSettingsStore get _store =>
      _ref.read(breathingSettingsStoreProvider);
  NotificationService get _notifications =>
      _ref.read(notificationServiceProvider);

  Future<void> completeSet(BreathingReminderCopy copy) async {
    final userId = _ref.read(effectiveUserIdProvider);
    if (userId == null) return;
    await _ref
        .read(breathingLocalDataSourceProvider)
        .addSet(userId, waterDayKey(_ref.read(breathingClockProvider)()));
    _ref.invalidate(breathingTodayProvider);
    _ref
        .read(analyticsServiceProvider)
        .track(FunnelEvents.breathingSetCompleted);
    await rescheduleReminders(copy);
  }

  Future<void> setMethod(BreathingMethod method) async {
    await _store.setMethod(method);
    _ref.invalidate(breathingSettingsProvider);
  }

  Future<void> setEasy(bool easy) async {
    await _store.setEasy(easy);
    _ref.invalidate(breathingSettingsProvider);
  }

  Future<void> setGoal(int sets, BreathingReminderCopy copy) async {
    await _store.setGoal(sets);
    _ref.invalidate(breathingSettingsProvider);
    await rescheduleReminders(copy);
  }

  /// False only when the OS permission was denied.
  Future<bool> setReminderEnabled(
    bool enabled,
    BreathingReminderCopy copy,
  ) async {
    if (enabled && !await _notifications.requestPermission()) return false;
    await _store.setReminderEnabled(enabled);
    _ref.invalidate(breathingSettingsProvider);
    if (enabled) {
      _ref
          .read(analyticsServiceProvider)
          .track(FunnelEvents.breathingReminderEnabled);
    }
    await rescheduleReminders(copy);
    return true;
  }

  Future<void> setReminderMinute(int minute, BreathingReminderCopy copy) async {
    await _store.setReminderMinute(minute);
    _ref.invalidate(breathingSettingsProvider);
    await rescheduleReminders(copy);
  }

  Future<void> rescheduleReminders(BreathingReminderCopy copy) async {
    try {
      final userId = _ref.read(effectiveUserIdProvider);
      if (userId == null || !_store.reminderEnabled) {
        await _notifications.cancelBreathingReminders();
        return;
      }
      final now = _ref.read(breathingClockProvider)();
      final sets = await _ref
          .read(breathingLocalDataSourceProvider)
          .setsOn(userId, waterDayKey(now));
      await _notifications.rescheduleBreathingReminders(
        times: breathingReminderTimes(
          now: now,
          minuteOfDay: _store.reminderMinute,
          goalMet: sets >= _store.goal,
        ),
        title: copy.title,
        body: copy.body,
      );
    } catch (e) {
      debugPrint('[Breathing] reminder reschedule failed: $e');
    }
  }
}

final breathingControllerProvider = Provider<BreathingController>(
  BreathingController.new,
);
