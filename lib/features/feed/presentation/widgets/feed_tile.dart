import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../config/router/route_names.dart';
import '../../../../core/constants/score_constants.dart';
import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/cozy_tokens.dart';
import '../../../activity/presentation/health_display.dart';
import '../../../meals/domain/entities/meal_entry_entity.dart';
import '../../../meals/presentation/meal_actions.dart';
import '../../../meals/presentation/meal_display.dart';
import '../../domain/feed_item.dart';

/// One row of a day card. The colour says what it is: meals peach, water sky,
/// fasting lilac, workouts mint.
class FeedTile extends ConsumerWidget {
  final FeedItem item;

  const FeedTile({super.key, required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final cozy = context.colors.cozy;
    return switch (item) {
      MealFeedItem(:final meal) => _Row(
        tint: cozy.peach,
        icon: Icons.restaurant_rounded,
        photoPath: meal.photoThumbnailPath,
        title: displayMealName(l10n, meal),
        detail: _mealDetail(context, meal),
        at: meal.capturedAt,
        onTap: () => context.pushNamed(RouteNames.mealDetail, extra: meal),
        onLongPress: () =>
            confirmAndDeleteMeal(context: context, ref: ref, meal: meal),
      ),
      WaterFeedItem(:final water, :final hasTime, :final at) => _Row(
        tint: cozy.sky,
        icon: Icons.water_drop_rounded,
        title: l10n.waterTitle,
        detail: l10n.waterGlassesProgress(water.glasses, water.goalGlasses),
        at: hasTime ? at : null,
        onTap: () => context.pushNamed(RouteNames.water),
      ),
      FastingFeedItem(:final session, :final at) => _Row(
        tint: cozy.lilac,
        icon: Icons.timer_outlined,
        title: l10n.fastingTitle,
        // A running fast shows its start: the card above counts it live.
        detail: session.endedAt == null
            ? null
            : l10n.fastingElapsed(_hoursMinutes(session.elapsed(at))),
        at: session.endedAt ?? session.startedAt,
        onTap: () => context.pushNamed(RouteNames.fasting),
      ),
      WorkoutFeedItem(:final workout, :final at) => _Row(
        tint: cozy.mint,
        icon: Icons.directions_run_rounded,
        title: workoutName(l10n, workout.kind),
        detail: workoutDetail(context, workout),
        at: at,
      ),
    };
  }

  static String _mealDetail(BuildContext context, MealEntryEntity meal) {
    final l10n = context.l10n;
    final kcal = l10n.feedKcal('${meal.calories.round()}');
    final hp = meal.hpScore;
    if (hp == null) return kcal;
    return '$kcal · ${l10n.scoreLabel} ${ScoreConstants.displayHp(hp)}/100';
  }

  static String _hoursMinutes(Duration d) =>
      '${d.inHours}:${(d.inMinutes % 60).toString().padLeft(2, '0')}';
}

class _Row extends StatelessWidget {
  final CozyTint tint;
  final IconData icon;
  final String? photoPath;
  final String title;
  final String? detail;
  final DateTime? at;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const _Row({
    required this.tint,
    required this.icon,
    this.photoPath,
    required this.title,
    required this.detail,
    required this.at,
    this.onTap,
    this.onLongPress,
  });

  static const _iconSize = 40.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final placeholder = ColoredBox(
      color: tint.surface,
      child: Icon(icon, size: 20, color: tint.ink),
    );

    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            ClipOval(
              child: SizedBox.square(
                dimension: _iconSize,
                child: photoPath == null
                    ? placeholder
                    : Image.file(
                        File(photoPath!),
                        fit: BoxFit.cover,
                        cacheWidth: 120,
                        errorBuilder: (_, _, _) => placeholder,
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  if (detail case final text?)
                    Text(
                      text,
                      style: TextStyle(color: colors.textMuted, fontSize: 12.5),
                    ),
                ],
              ),
            ),
            if (at case final time?) ...[
              const SizedBox(width: 8),
              Text(
                DateFormat.Hm(
                  Localizations.localeOf(context).toString(),
                ).format(time.toLocal()),
                style: TextStyle(color: colors.textMuted, fontSize: 12.5),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
