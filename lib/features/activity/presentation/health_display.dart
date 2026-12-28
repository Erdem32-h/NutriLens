import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/extensions/l10n_extension.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/health_data.dart';
import '../domain/health_rules.dart';
import 'providers/activity_provider.dart';

/// "7 h 12 min", or only the minutes below an hour.
String formatHealthDuration(AppLocalizations l10n, Duration d) {
  final minutes = (d.inSeconds / 60).round();
  return minutes < 60
      ? l10n.healthDurationM('$minutes')
      : l10n.healthDurationHm('${minutes ~/ 60}', '${minutes % 60}');
}

String formatDistance(BuildContext context, double meters) {
  final locale = Localizations.localeOf(context).toLanguageTag();
  return context.l10n.healthDistanceKm(
    NumberFormat('#,##0.#', locale).format(meters / 1000),
  );
}

String workoutName(AppLocalizations l10n, WorkoutKind kind) => switch (kind) {
  WorkoutKind.walking => l10n.workoutWalking,
  WorkoutKind.running => l10n.workoutRunning,
  WorkoutKind.cycling => l10n.workoutCycling,
  WorkoutKind.swimming => l10n.workoutSwimming,
  WorkoutKind.hiking => l10n.workoutHiking,
  WorkoutKind.strength => l10n.workoutStrength,
  WorkoutKind.yoga => l10n.workoutYoga,
  WorkoutKind.other => l10n.workoutOther,
};

/// Why the period that ended at [end] is empty: Android doesn't let apps read
/// what is older than [recentHealthDays].
String emptyPeriodText(BuildContext context, DateTime end, DateTime now) =>
    Theme.of(context).platform == TargetPlatform.android &&
        !end.isAfter(addDays(dayOf(now), 1 - recentHealthDays))
    ? context.l10n.healthTooOld
    : context.l10n.trendsNoRecord;

/// Duration, distance and calories; what wasn't recorded is left out.
String workoutDetail(BuildContext context, Workout workout) => [
  formatHealthDuration(context.l10n, workout.duration),
  if (workout.distanceMeters case final meters?)
    formatDistance(context, meters),
  if (workout.kcal case final kcal?) context.l10n.feedKcal('$kcal'),
].join(' · ');
