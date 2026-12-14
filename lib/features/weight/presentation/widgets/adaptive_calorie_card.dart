import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/cozy_tile.dart';
import '../../../profile/presentation/providers/user_metrics_provider.dart';
import '../providers/weight_provider.dart';

/// Kilo gidişatı + öğün verisine dayalı uyarlanan kalori hedefi öneri kartı.
class AdaptiveCalorieCard extends ConsumerWidget {
  const AdaptiveCalorieCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final adaptedKcal = ref.watch(adaptedCalorieTargetProvider);
    final suggestionAsync = ref.watch(adaptiveCalorieSuggestionProvider);
    final suggestion = suggestionAsync.asData?.value;

    if (suggestion == null && adaptedKcal == null) {
      return const SizedBox.shrink();
    }

    final colors = context.colors;
    final l10n = context.l10n;
    final tint = colors.cozy.peach;

    if (suggestion != null) {
      final deltaText = suggestion.deltaKcal > 0
          ? '+${suggestion.deltaKcal}'
          : '${suggestion.deltaKcal}';
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: cozyCardDecoration(context).copyWith(color: tint.surface),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.tune_rounded, color: tint.ink),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.adaptiveCalorieTitle,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: colors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              l10n.adaptiveCalorieBody(
                suggestion.avgIntakeKcal,
                suggestion.suggestedTargetKcal,
                deltaText,
              ),
              style: TextStyle(
                fontSize: 13,
                color: colors.cozy.bodyOnTint,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                FilledButton(
                  key: const ValueKey('adaptive-calorie-apply'),
                  onPressed: () async {
                    final now = ref.read(weightClockProvider)();
                    await ref
                        .read(adaptiveCalorieStoreProvider)
                        ?.apply(suggestion.suggestedTargetKcal, now);
                    ref.invalidate(adaptedCalorieTargetProvider);
                    ref.invalidate(adaptiveCalorieSuggestionProvider);
                  },
                  child: Text(
                    l10n.adaptiveCalorieApply(suggestion.suggestedTargetKcal),
                  ),
                ),
                const SizedBox(width: 8),
                TextButton(
                  key: const ValueKey('adaptive-calorie-dismiss'),
                  onPressed: () async {
                    final now = ref.read(weightClockProvider)();
                    await ref.read(adaptiveCalorieStoreProvider)?.dismiss(now);
                    ref.invalidate(adaptiveCalorieSuggestionProvider);
                  },
                  child: Text(l10n.adaptiveCalorieDismiss),
                ),
              ],
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: cozyCardDecoration(context).copyWith(color: tint.surface),
      child: Row(
        children: [
          Icon(Icons.tune_rounded, size: 18, color: tint.ink),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              l10n.adaptiveCalorieActive(adaptedKcal!),
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: colors.cozy.bodyOnTint,
              ),
            ),
          ),
          TextButton(
            key: const ValueKey('adaptive-calorie-reset'),
            onPressed: () async {
              await ref.read(adaptiveCalorieStoreProvider)?.clear();
              ref.invalidate(adaptedCalorieTargetProvider);
              ref.invalidate(adaptiveCalorieSuggestionProvider);
            },
            child: Text(l10n.adaptiveCalorieReset),
          ),
        ],
      ),
    );
  }
}
