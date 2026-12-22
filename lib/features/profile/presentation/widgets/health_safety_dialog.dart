import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/services/health_safety_store.dart';
import '../../../../core/theme/app_colors.dart';

/// Asks the health question and stores the answer. Resolves false when the
/// user closed the dialog without answering.
Future<bool> askHealthSafety(BuildContext context, WidgetRef ref) async {
  final notifier = ref.read(healthSafetyProvider.notifier);
  final l10n = context.l10n;
  final answer = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      scrollable: true,
      title: Text(l10n.healthSafetyTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.healthSafetyConditions),
          const SizedBox(height: 12),
          Text(
            l10n.healthSafetyPrivacy,
            style: TextStyle(
              fontSize: 12,
              color: dialogContext.colors.textMuted,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: Text(l10n.healthSafetyYes),
        ),
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: Text(l10n.healthSafetyNo),
        ),
      ],
    ),
  );
  if (answer == null) return false;
  await notifier.answer(answer);
  return true;
}

/// [askHealthSafety], skipped when the user already answered.
Future<bool> ensureHealthSafetyAnswered(
  BuildContext context,
  WidgetRef ref,
) async =>
    ref.read(healthSafetyProvider) != null ||
    await askHealthSafety(context, ref);
