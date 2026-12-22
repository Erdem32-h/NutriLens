import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/extensions/l10n_extension.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../profile/presentation/widgets/health_safety_dialog.dart';
import '../domain/weight_entry.dart';
import 'providers/weight_provider.dart';
import 'widgets/weight_dialog.dart';

WeightReminderCopy weightReminderCopy(AppLocalizations l10n) =>
    (title: l10n.weightReminderTitle, body: l10n.weightReminderBody);

String formatKg(BuildContext context, double kg) => NumberFormat(
  '#0.#',
  Localizations.localeOf(context).toLanguageTag(),
).format(kg);

/// With an explicit sign; a change that rounds to zero shows a plain 0.
String formatKgChange(BuildContext context, double kg) {
  final size = formatKg(context, kg.abs());
  if (kg.abs() < 0.05) return size;
  return kg > 0 ? '+$size' : '−$size';
}

/// Runs a local write and reports a failure instead of dropping it.
Future<void> _guarded(
  BuildContext context,
  Future<void> Function() write,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final message = context.l10n.saveFailedDatabase;
  try {
    await write();
  } catch (e) {
    debugPrint('[Weight] write failed: $e');
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }
}

Future<void> logWeight(
  BuildContext context,
  WidgetRef ref, {
  required double? currentKg,
  required String source,
}) async {
  final l10n = context.l10n;
  final controller = ref.read(weightControllerProvider);
  final result = await showWeightDialog(
    context,
    title: l10n.weightAddTitle,
    label: l10n.metricsWeightLabel,
    initialKg: currentKg,
  );
  final kg = result?.weightKg;
  if (kg == null || !context.mounted) return;
  HapticFeedback.lightImpact();
  await _guarded(
    context,
    () => controller.log(kg, weightReminderCopy(l10n), source: source),
  );
}

Future<void> editWeight(
  BuildContext context,
  WidgetRef ref,
  WeightEntry entry, {
  required bool canDelete,
}) async {
  final l10n = context.l10n;
  final controller = ref.read(weightControllerProvider);
  final result = await showWeightDialog(
    context,
    title: l10n.weightEditTitle,
    label: l10n.metricsWeightLabel,
    initialKg: entry.weightKg,
    removeLabel: canDelete ? l10n.delete : null,
  );
  if (result == null || !context.mounted) return;
  final kg = result.weightKg;
  if (kg != null) {
    await _guarded(
      context,
      () => controller.edit(entry.day, kg, weightReminderCopy(l10n)),
    );
    return;
  }
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(l10n.weightDeleteConfirm),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: Text(l10n.keepData),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: Text(l10n.delete),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;
  await _guarded(
    context,
    () => controller.delete(entry.day, weightReminderCopy(l10n)),
  );
}

Future<void> editWeightTarget(
  BuildContext context,
  WidgetRef ref, {
  required double? targetKg,
}) async {
  if (!await ensureHealthSafetyAnswered(context, ref) || !context.mounted) {
    return;
  }
  final l10n = context.l10n;
  final controller = ref.read(weightControllerProvider);
  final result = await showWeightDialog(
    context,
    title: targetKg == null ? l10n.weightSetGoal : l10n.weightChangeGoal,
    label: l10n.metricsTargetWeightLabel,
    initialKg: targetKg,
    removeLabel: targetKg == null ? null : l10n.weightRemoveGoal,
  );
  if (result == null || !context.mounted) return;
  await _guarded(
    context,
    () => controller.setTarget(result.weightKg, weightReminderCopy(l10n)),
  );
}

Future<void> setWeightReminder(
  BuildContext context,
  WidgetRef ref,
  bool enabled,
) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final ok = await ref
      .read(weightControllerProvider)
      .setReminderEnabled(enabled, weightReminderCopy(l10n));
  if (!ok) {
    messenger.showSnackBar(SnackBar(content: Text(l10n.waterPermissionDenied)));
  }
}
