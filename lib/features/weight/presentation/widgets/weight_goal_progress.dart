import 'package:flutter/material.dart';

import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/weight_progress.dart';
import '../weight_actions.dart';

/// The goal bar with its "2.6 / 10 kg" label, shared by the card and screen.
class WeightGoalProgress extends StatelessWidget {
  final WeightProgress progress;

  const WeightGoalProgress({super.key, required this.progress});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final ink = colors.cozy.mint.ink;
    final label = progress.reached
        ? l10n.weightGoalReached
        : l10n.weightGoalProgress(
            formatKg(context, progress.doneKg),
            formatKg(context, progress.totalKg),
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: progress.fraction,
            minHeight: 10,
            color: ink,
            backgroundColor: ink.withValues(alpha: 0.18),
            semanticsLabel: l10n.weightGoalValue(
              formatKg(context, progress.targetKg),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: colors.textPrimary,
          ),
        ),
      ],
    );
  }
}
