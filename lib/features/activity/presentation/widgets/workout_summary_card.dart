import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/cozy_tile.dart';
import '../../../meals/presentation/providers/meal_chart_provider.dart';
import '../health_display.dart';
import '../providers/activity_provider.dart';

/// Workouts of the picked period added up; absent for someone without any.
class WorkoutSummaryCard extends ConsumerWidget {
  const WorkoutSummaryCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final range = ref.watch(trendsRangeProvider);
    // Null while the picked period loads.
    final read = ref.watch(periodWorkoutsProvider).dataFor(range);
    final workouts = read ?? const [];
    final any =
        workouts.isNotEmpty ||
        (ref.watch(recentHealthProvider).value?.workouts.isNotEmpty ?? false);
    if (!any) return const SizedBox.shrink();

    final l10n = context.l10n;
    final colors = context.colors;
    final tint = colors.cozy.mint;
    final duration = workouts.fold(
      Duration.zero,
      (sum, workout) => sum + workout.duration,
    );
    final meters = workouts.fold<double>(
      0,
      (sum, workout) => sum + (workout.distanceMeters ?? 0),
    );
    final detail = read == null
        ? ''
        : workouts.isEmpty
        ? emptyPeriodText(
            context,
            range.end,
            ref.watch(activityClockProvider)(),
          )
        : [
            formatHealthDuration(l10n, duration),
            if (meters > 0) formatDistance(context, meters),
          ].join(' · ');

    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: cozyCardDecoration(context).copyWith(color: tint.surface),
        child: Row(
          children: [
            Icon(Icons.directions_run_rounded, color: tint.ink),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    workouts.isEmpty
                        ? l10n.workoutOther
                        : l10n.healthWorkoutCount(workouts.length),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: colors.textPrimary,
                    ),
                  ),
                  Text(
                    detail,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: colors.cozy.bodyOnTint,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
