import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../config/router/route_names.dart';
import '../../../../core/constants/score_constants.dart';
import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_tap_card.dart';
import '../../../../core/widgets/cozy_tile.dart';
import '../../domain/entities/meal_entry_entity.dart';
import '../meal_actions.dart';
import '../meal_display.dart';

/// One meal in the full list. The day is in the header above it.
class MealTile extends ConsumerWidget {
  final MealEntryEntity meal;

  const MealTile({super.key, required this.meal});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final l10n = context.l10n;
    final time = DateFormat(
      'HH:mm',
      Localizations.localeOf(context).toString(),
    ).format(meal.capturedAt);
    final shownHp = meal.hpScore != null
        ? ScoreConstants.displayHp(meal.hpScore!)
        : null;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: AppTapCard(
        onTap: () => context.pushNamed(RouteNames.mealDetail, extra: meal),
        onLongPress: () =>
            confirmAndDeleteMeal(context: context, ref: ref, meal: meal),
        semanticLabel: displayMealName(l10n, meal),
        borderRadius: BorderRadius.circular(24),
        decoration: cozyCardDecoration(context),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 72,
                  height: 72,
                  child: meal.photoThumbnailPath != null
                      ? Image.file(
                          File(meal.photoThumbnailPath!),
                          fit: BoxFit.cover,
                          cacheWidth: 216,
                          errorBuilder: (context, error, stackTrace) =>
                              _thumbFallback(colors),
                        )
                      : _thumbFallback(colors),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayMealName(l10n, meal),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${displayMealBrand(l10n, meal.brand)} • $time',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: colors.textMuted, fontSize: 12),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _Pill(text: '${meal.calories.round()} kcal'),
                        if (shownHp != null)
                          _Pill(
                            text: '${context.l10n.scoreLabel} $shownHp/100',
                          ),
                        if (meal.confidence != null)
                          _Pill(text: '%${(meal.confidence! * 100).round()}'),
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, size: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _thumbFallback(AppColorsExtension colors) {
    return Container(
      color: colors.surface,
      child: Icon(Icons.restaurant_rounded, color: colors.textMuted),
    );
  }
}

class _Pill extends StatelessWidget {
  final String text;

  const _Pill({required this.text});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: colors.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: colors.primary,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
