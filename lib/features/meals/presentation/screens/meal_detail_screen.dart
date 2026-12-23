import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/score_constants.dart';
import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../product/presentation/widgets/bento_nutrition_grid.dart';
import '../../../product/presentation/widgets/editorial_nutrient_table.dart';
import '../../../product/presentation/widgets/health_score_bar.dart';
import '../../../profile/presentation/providers/user_metrics_provider.dart';
import '../../domain/entities/meal_entry_entity.dart';
import '../meal_actions.dart';
import '../meal_display.dart';
import 'meal_edit_screen.dart';

class MealDetailScreen extends ConsumerStatefulWidget {
  final MealEntryEntity meal;

  const MealDetailScreen({super.key, required this.meal});

  @override
  ConsumerState<MealDetailScreen> createState() => _MealDetailScreenState();
}

class _MealDetailScreenState extends ConsumerState<MealDetailScreen> {
  late MealEntryEntity meal;

  final _addAgainGuard = AddAgainGuard();

  @override
  void initState() {
    super.initState();
    meal = widget.meal;
  }

  Future<void> _edit() async {
    final updated = await Navigator.of(context).push<MealEntryEntity>(
      MaterialPageRoute(builder: (_) => MealEditScreen(meal: meal)),
    );
    if (updated != null && mounted) setState(() => meal = updated);
  }

  Future<void> _addAgain() => _addAgainGuard.run(
    () => logMealAgain(context: context, ref: ref, meal: meal),
  );

  Future<void> _delete() async {
    final deleted = await confirmAndDeleteMeal(
      context: context,
      ref: ref,
      meal: meal,
    );
    if (deleted && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final time = DateFormat(
      'dd MMMM yyyy, HH:mm',
      Localizations.localeOf(context).toString(),
    ).format(meal.capturedAt);
    final mealName = displayMealName(l10n, meal);
    final mealBrand = displayMealBrand(l10n, meal.brand);

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        title: Text(mealName),
        backgroundColor: Colors.transparent,
        actions: [
          IconButton(
            icon: const Icon(Icons.playlist_add_rounded),
            tooltip: l10n.mealRepeatAction,
            onPressed: _addAgain,
          ),
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: l10n.edit,
            onPressed: _edit,
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: l10n.delete,
            onPressed: _delete,
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (meal.photoThumbnailPath != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: AspectRatio(
                    aspectRatio: 16 / 9,
                    child: Image.file(
                      File(meal.photoThumbnailPath!),
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stack) =>
                          _photoFallback(colors),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                mealName,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: colors.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                '$mealBrand • $time',
                style: TextStyle(fontSize: 13, color: colors.textMuted),
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _Chip(text: '${meal.calories.round()} kcal', colors: colors),
                  if (meal.hpScore != null)
                    _Chip(
                      text:
                          '${l10n.scoreLabel} ${ScoreConstants.displayHp(meal.hpScore!)}/100',
                      colors: colors,
                    ),
                  if (meal.confidence != null)
                    _Chip(
                      text:
                          '%${(meal.confidence! * 100).round()} ${l10n.confidenceSuffix}',
                      colors: colors,
                    ),
                ],
              ),
            ),
            if (meal.hpScore != null) ...[
              const SizedBox(height: 16),
              HealthScoreBar(hpScore: meal.hpScore!),
            ],
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Consumer(
                builder: (context, ref, _) {
                  return Column(
                    children: [
                      BentoNutritionGrid(
                        nutriments: meal.nutriments,
                        dailyCalories: ref.watch(dailyCalorieTargetProvider),
                      ),
                      const SizedBox(height: 16),
                      EditorialNutrientTable(
                        nutriments: meal.nutriments,
                        basisLabel: meal.portionGrams != null
                            ? l10n.nutritionBasisGrams(meal.portionGrams!)
                            : l10n.nutritionBasisPortion,
                        personalDailyCalories: ref.watch(
                          personalDailyCaloriesProvider,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            if ((meal.ingredientsText ?? '').isNotEmpty) ...[
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.ingredientsTitle,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      meal.ingredientsText!,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.5,
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _photoFallback(AppColorsExtension colors) {
    return Container(
      color: colors.surface,
      child: Center(
        child: Icon(
          Icons.restaurant_rounded,
          size: 40,
          color: colors.textMuted,
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String text;
  final AppColorsExtension colors;

  const _Chip({required this.text, required this.colors});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: colors.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: colors.primary,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
