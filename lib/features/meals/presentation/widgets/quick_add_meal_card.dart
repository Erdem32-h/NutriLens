import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/router/route_names.dart';
import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_tap_card.dart';
import '../../../../core/widgets/cozy_tile.dart';
import '../../../scanner/presentation/providers/scanner_mode_provider.dart';
import '../../domain/entities/meal_entry_entity.dart';
import '../../domain/services/meal_quick_add.dart';
import '../meal_actions.dart';
import '../meal_display.dart';
import '../providers/meal_provider.dart';
import '../screens/meal_text_screen.dart';

/// One row to log a meal: type what was eaten or photograph it. Recent meals
/// below are one tap away.
class QuickAddMealCard extends ConsumerStatefulWidget {
  const QuickAddMealCard({super.key});

  @override
  ConsumerState<QuickAddMealCard> createState() => _QuickAddMealCardState();
}

class _QuickAddMealCardState extends ConsumerState<QuickAddMealCard> {
  final _addAgainGuard = AddAgainGuard();

  Future<void> _repeat(MealEntryEntity meal) => _addAgainGuard.run(
    () => logMealAgain(context: context, ref: ref, meal: meal),
  );

  void _openTextEntry() {
    // rootNavigator: typing needs the whole screen, not what is left over
    // above the shell's ad banner and nav bar.
    Navigator.of(
      context,
      rootNavigator: true,
    ).push(MaterialPageRoute<void>(builder: (_) => const MealTextScreen()));
  }

  void _openCamera() {
    // 1 = AI food analysis, not the barcode reader.
    ref.read(pendingScannerModeProvider.notifier).state = 1;
    context.pushNamed(RouteNames.scanner);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final recent = recentDistinctMeals(
      ref.watch(mealsProvider).value ?? const [],
      labelOf: (meal) => quickMealLabel(l10n, meal),
    );

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: cozyCardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: AppTapCard(
                  onTap: _openTextEntry,
                  borderRadius: BorderRadius.circular(16),
                  decoration: BoxDecoration(
                    color: colors.background,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.edit_note_rounded,
                            size: 20,
                            color: colors.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              l10n.quickAddTextAction,
                              style: TextStyle(color: colors.textSecondary),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                key: const ValueKey('quick-add-camera'),
                tooltip: l10n.scanFood,
                constraints: const BoxConstraints.tightFor(
                  width: 48,
                  height: 48,
                ),
                onPressed: _openCamera,
                icon: const Icon(Icons.photo_camera_rounded),
              ),
            ],
          ),
          if (recent.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              l10n.quickAddRecentTitle,
              style: TextStyle(fontSize: 12.5, color: colors.textMuted),
            ),
            const SizedBox(height: 6),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final meal in recent) ...[
                    _RecentMealChip(meal: meal, onTap: () => _repeat(meal)),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RecentMealChip extends StatelessWidget {
  final MealEntryEntity meal;
  final VoidCallback onTap;

  const _RecentMealChip({required this.meal, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final label = quickMealLabel(l10n, meal);
    return ActionChip(
      avatar: const Icon(Icons.add_rounded, size: 18),
      tooltip: l10n.mealRepeatNamed(label),
      label: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 220),
        // The calories stay readable however long the name is.
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
            Text(' · ${meal.calories.round()} kcal'),
          ],
        ),
      ),
      onPressed: onTap,
    );
  }
}
