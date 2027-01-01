import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/router/route_names.dart';
import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_tap_card.dart';
import '../../../../core/widgets/cozy_tile.dart';
import '../../../profile/presentation/providers/user_metrics_provider.dart';
import '../../../profile/presentation/screens/metrics_wizard_screen.dart';
import '../../domain/weight_entry.dart';
import '../../domain/weight_progress.dart';
import '../providers/weight_provider.dart';
import '../weight_actions.dart';
import 'weight_goal_progress.dart';

/// Weight summary on the My Meals tab. Without body metrics it is the
/// invitation to enter them, since the calorie target needs all of them.
class WeightCard extends ConsumerWidget {
  const WeightCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final metricsAsync = ref.watch(userMetricsProvider);
    if (!metricsAsync.hasValue) return const SizedBox.shrink();
    final metrics = metricsAsync.value;
    if (metrics == null) return const _SetupCard();

    final colors = context.colors;
    final l10n = context.l10n;
    final tint = colors.cozy.mint;
    final entries =
        ref.watch(weightEntriesProvider).value ?? const <WeightEntry>[];
    final target = metrics.targetWeightKg;
    final progress = weightProgress(entries, target);
    final change = weightChange(entries, ref.watch(weightClockProvider)());
    final details = [
      if (target != null) l10n.weightGoalValue(formatKg(context, target)),
      if (change != null)
        l10n.weightLast30Days(formatKgChange(context, change)),
    ];

    return AppTapCard(
      onTap: () => context.pushNamed(RouteNames.weight),
      semanticLabel: l10n.weightTitle,
      borderRadius: BorderRadius.circular(24),
      decoration: cozyCardDecoration(context).copyWith(color: tint.surface),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.monitor_weight_outlined, color: tint.ink),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.weightValue(formatKg(context, metrics.weightKg)),
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: colors.textPrimary,
                    ),
                  ),
                ),
                FilledButton.tonal(
                  onPressed: () => logWeight(
                    context,
                    ref,
                    currentKg: metrics.weightKg,
                    source: 'card',
                  ),
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  child: Text(l10n.weightAdd),
                ),
              ],
            ),
            if (progress != null) ...[
              const SizedBox(height: 8),
              WeightGoalProgress(progress: progress),
            ],
            if (details.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                details.join(' · '),
                style: TextStyle(fontSize: 12.5, color: colors.cozy.bodyOnTint),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SetupCard extends StatelessWidget {
  const _SetupCard();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final tint = colors.cozy.mint;
    return AppTapCard(
      onTap: () => Navigator.of(context, rootNavigator: true).push(
        MaterialPageRoute<void>(builder: (_) => const MetricsWizardScreen()),
      ),
      semanticLabel: l10n.weightSetupTitle,
      borderRadius: BorderRadius.circular(24),
      decoration: cozyCardDecoration(context).copyWith(color: tint.surface),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(Icons.monitor_weight_outlined, color: tint.ink),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.weightSetupTitle,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l10n.weightSetupBody,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: colors.cozy.bodyOnTint,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: tint.ink),
          ],
        ),
      ),
    );
  }
}
