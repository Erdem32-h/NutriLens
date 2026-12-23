import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/services/nutrient_targets.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../profile/presentation/providers/user_metrics_provider.dart';
import '../../domain/entities/meal_entry_entity.dart';

/// Protein and fibre eaten today against the daily target. Both are "at
/// least" targets, so being over one is never shown as a problem.
class DailyNutrientProgress extends ConsumerWidget {
  /// Today's meals.
  final List<MealEntryEntity> meals;

  const DailyNutrientProgress({super.key, required this.meals});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (meals.isEmpty) return const SizedBox.shrink();

    final colors = context.colors;
    final l10n = context.l10n;
    final protein = NutrientIntake.sum(meals.map((m) => m.nutriments.proteins));
    final fiber = NutrientIntake.sum(meals.map((m) => m.nutriments.fiber));

    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _NutrientBar(
                  id: 'protein',
                  label: l10n.proteinLabel,
                  grams: protein.grams,
                  target: ref.watch(dailyProteinTargetProvider),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _NutrientBar(
                  id: 'fiber',
                  label: l10n.fiberLabel,
                  grams: fiber.grams,
                  target: kFiberTargetGrams,
                ),
              ),
              const SizedBox(width: 8),
              Tooltip(
                message: l10n.nutrientTargetsInfo,
                triggerMode: TooltipTriggerMode.tap,
                showDuration: const Duration(seconds: 8),
                margin: const EdgeInsets.symmetric(horizontal: 24),
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Icon(
                    Icons.info_outline_rounded,
                    size: 18,
                    color: colors.textMuted,
                  ),
                ),
              ),
            ],
          ),
          if (protein.unknownCount + fiber.unknownCount > 0) ...[
            const SizedBox(height: 8),
            Text(
              l10n.nutrientDataMissing,
              style: TextStyle(fontSize: 11, color: colors.textMuted),
            ),
          ],
        ],
      ),
    );
  }
}

class _NutrientBar extends StatelessWidget {
  final String id;
  final String label;
  final double grams;

  /// Null shows the amount alone.
  final int? target;

  const _NutrientBar({
    required this.id,
    required this.label,
    required this.grams,
    required this.target,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final target = this.target;
    final reached = target != null && grams >= target;
    // Rounded down, so "25 / 25 g" always means the target is reached.
    final eaten = grams.floor();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Wraps to two lines instead of cutting the numbers off.
        Wrap(
          spacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              label,
              style: TextStyle(fontSize: 12, color: colors.textSecondary),
            ),
            Text(
              target == null ? '$eaten g' : '$eaten / $target g',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: colors.textPrimary,
              ),
            ),
            if (reached)
              Icon(Icons.check_circle_rounded, size: 14, color: colors.primary),
          ],
        ),
        if (target != null) ...[
          const SizedBox(height: 6),
          ExcludeSemantics(
            child: LinearProgressIndicator(
              key: ValueKey('nutrient-bar-$id'),
              value: (grams / target).clamp(0.0, 1.0),
              minHeight: 6,
              borderRadius: BorderRadius.circular(3),
              color: colors.primary,
              backgroundColor: colors.border.withValues(alpha: 0.35),
            ),
          ),
        ],
      ],
    );
  }
}
