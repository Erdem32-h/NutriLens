import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/router/route_names.dart';
import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_tap_card.dart';
import '../../../../core/widgets/cozy_tile.dart';
import '../breathing_copy.dart';
import '../providers/breathing_provider.dart';

/// Today's sets against the goal. The button starts the last used method straight away; the
/// card opens the methods.
class BreathingCard extends ConsumerWidget {
  const BreathingCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final l10n = context.l10n;
    final tint = colors.cozy.lilac;
    final settings = ref.watch(breathingSettingsProvider);
    final sets = ref.watch(breathingTodayProvider).value ?? 0;
    final met = sets >= settings.goal;

    return AppTapCard(
      onTap: () => context.pushNamed(RouteNames.breathing),
      semanticLabel: l10n.breathingTitle,
      borderRadius: BorderRadius.circular(24),
      decoration: cozyCardDecoration(context).copyWith(color: tint.surface),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(Icons.air_rounded, color: tint.ink),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.breathingTitle,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${l10n.breathingProgress(sets, settings.goal)} · '
                    '${met ? l10n.waterGoalReached : breathingMethodName(l10n, settings.method)}',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: colors.cozy.bodyOnTint,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.tonal(
              key: const ValueKey('breathing-card-start'),
              onPressed: () => context.pushNamed(RouteNames.breathingSession),
              style: FilledButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 14),
              ),
              child: Text(l10n.start),
            ),
          ],
        ),
      ),
    );
  }
}
