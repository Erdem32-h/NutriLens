import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/analytics/analytics_event.dart';
import '../../../core/analytics/analytics_provider.dart';
import '../../../core/analytics/failure_reason.dart';
import '../../../core/extensions/l10n_extension.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/session/app_session.dart';
import '../../fasting/presentation/fasting_actions.dart';
import '../../fasting/presentation/providers/fasting_provider.dart';
import '../domain/entities/meal_entry_entity.dart';
import '../domain/services/meal_quick_add.dart';
import 'meal_display.dart';
import 'providers/meal_logger.dart';

/// Saving a meal breaks a running fast, so ask before anything is written.
/// Returns false when the user backs out (or the screen is gone); otherwise
/// the fast, if there was one, has been ended.
Future<bool> confirmMealBreaksFast(BuildContext context, WidgetRef ref) async {
  // Read fresh, not from a watched value.
  final activeFast = await ref.read(activeFastProvider.future);
  if (!context.mounted) return false;
  if (activeFast == null) return true;
  final elapsed = activeFast.elapsed(ref.read(fastingClockProvider)());
  if (!await confirmMealDuringFast(context, elapsed)) return false;
  if (!context.mounted) return false;
  await ref.read(fastingControllerProvider).end(source: 'meal_save');
  return context.mounted;
}

/// Logs a meal that needs no result screen and offers to undo it. [build]
/// gets the new entry's id, owner and time. Returns whether it was saved; a
/// failure is shown to the user here.
Future<bool> logQuickMeal({
  required BuildContext context,
  required WidgetRef ref,
  required String source,
  required MealEntryEntity Function(String id, String userId, DateTime now)
  build,
}) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  // Captured up front: the caller may be gone by the time these are needed.
  final logger = ref.read(mealLoggerProvider);
  final notifications = ref.read(notificationServiceProvider);
  final analytics = ref.read(analyticsServiceProvider);
  final userId = ref.read(effectiveUserIdProvider);
  if (userId == null) {
    messenger.showSnackBar(SnackBar(content: Text(l10n.saveFailedAuth)));
    return false;
  }

  final MealEntryEntity meal;
  try {
    if (!await confirmMealBreaksFast(context, ref)) return false;
    meal = build(const Uuid().v4(), userId, DateTime.now());
    await logger.save(meal, source: source);
  } catch (e) {
    debugPrint('[QuickMeal] save failed: $e');
    analytics.track(
      FunnelEvents.mealSaveFailed,
      props: {'reason': authFailureReason(e)},
    );
    messenger.showSnackBar(SnackBar(content: Text(l10n.saveFailed)));
    return false;
  }

  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(l10n.mealAddedToday(quickMealLabel(l10n, meal))),
        behavior: SnackBarBehavior.floating,
        // A snack bar with an action stays until tapped unless told not to.
        persist: false,
        action: SnackBarAction(
          label: l10n.undo,
          onPressed: () => logger.delete(meal),
        ),
      ),
    );

  // The meal is saved by now, so a failure here must not read as a save error.
  try {
    await notifications.rescheduleDailyReminder(
      mealLoggedToday: true,
      title: l10n.mealReminderTitle,
      body: l10n.mealReminderBody,
    );
  } catch (e) {
    debugPrint('[QuickMeal] daily reminder update failed: $e');
  }
  return true;
}

/// Drops the second tap of a double tap on an "add again" button. Saving takes
/// only milliseconds, so "still saving" alone would let that tap through and
/// log the meal twice.
class AddAgainGuard {
  static const _pause = Duration(seconds: 1);

  bool _busy = false;
  DateTime? _finishedAt;

  Future<void> run(Future<void> Function() action) async {
    final finishedAt = _finishedAt;
    if (_busy ||
        (finishedAt != null &&
            DateTime.now().difference(finishedAt).abs() < _pause)) {
      return;
    }
    _busy = true;
    try {
      await action();
    } finally {
      _busy = false;
      _finishedAt = DateTime.now();
    }
  }
}

/// Logs [meal] again, for now.
Future<bool> logMealAgain({
  required BuildContext context,
  required WidgetRef ref,
  required MealEntryEntity meal,
}) => logQuickMeal(
  context: context,
  ref: ref,
  source: 'repeat',
  build: (id, userId, now) =>
      repeatMeal(meal, id: id, userId: userId, now: now),
);

/// Shows the delete-confirmation dialog and, if confirmed, deletes [meal]
/// locally (+ best-effort cloud, for premium) and invalidates every
/// provider the meal list/detail/chart screens depend on. Shared by
/// [MealLogScreen]'s long-press and [MealDetailScreen]'s app bar action so
/// the cloud-sync-aware delete path lives in exactly one place.
///
/// Returns whether the meal was actually deleted (false on cancel).
Future<bool> confirmAndDeleteMeal({
  required BuildContext context,
  required WidgetRef ref,
  required MealEntryEntity meal,
}) async {
  final l10n = context.l10n;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(l10n.deleteMealTitle),
      content: Text(l10n.deleteMealConfirm(displayMealName(l10n, meal))),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: FilledButton.styleFrom(backgroundColor: Colors.red),
          child: Text(l10n.delete),
        ),
      ],
    ),
  );
  if (confirmed != true) return false;

  await ref.read(mealLoggerProvider).delete(meal);
  return true;
}
