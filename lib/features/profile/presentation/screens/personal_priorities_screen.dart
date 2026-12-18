import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/analytics/analytics_event.dart';
import '../../../../core/analytics/analytics_provider.dart';
import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/providers/monetization_provider.dart';
import '../../../../core/services/personal_fit_calculator.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/cozy_header.dart';
import '../../../../core/widgets/cozy_tile.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/personal_thresholds.dart';
import '../providers/personal_priorities_provider.dart';
import '../widgets/filter_selection_view.dart';

/// "My Priorities": the nutrition criteria the personal fit card rates a
/// product against. Selecting here never changes the HP Score.
class PersonalPrioritiesScreen extends ConsumerWidget {
  const PersonalPrioritiesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final selected = ref.watch(personalPrioritiesProvider);
    final thresholds = ref.watch(personalThresholdsProvider);
    final tint = context.colors.cozy.mint;

    return Scaffold(
      backgroundColor: context.colors.background,
      body: Column(
        children: [
          CozyHeader(
            title: l10n.personalPriorities,
            subtitle: l10n.personalPrioritiesSubtitle,
            tint: tint,
            onBack: () =>
                context.canPop() ? context.pop() : context.go('/profile'),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              children: [
                for (var i = 0; i < FitCriterion.values.length; i++) ...[
                  if (i > 0) const SizedBox(height: 12),
                  Builder(
                    builder: (context) {
                      final criterion = FitCriterion.values[i];
                      final (title, desc) = priorityTexts(l10n, criterion);
                      return FilterTile(
                        title: title,
                        subtitle: desc,
                        isSelected: selected.contains(criterion),
                        tint: tint,
                        onTap: () => _toggle(context, ref, criterion),
                      );
                    },
                  ),
                ],
                const SizedBox(height: 20),
                _CustomThresholdsSection(thresholds: thresholds),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CustomThresholdsSection extends ConsumerWidget {
  final PersonalThresholds thresholds;

  const _CustomThresholdsSection({required this.thresholds});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final l10n = context.l10n;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: cozyCardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.tune_rounded, size: 20, color: colors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.customThresholdsTitle,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: colors.textPrimary,
                  ),
                ),
              ),
              if (!thresholds.isEmpty)
                TextButton(
                  key: const ValueKey('thresholds-reset'),
                  // Free on purpose: thresholds keep applying after premium
                  // lapses, so there must be a way back to the defaults.
                  onPressed: () =>
                      ref.read(personalThresholdsProvider.notifier).reset(),
                  child: Text(l10n.customThresholdsReset),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            l10n.customThresholdsSubtitle,
            style: TextStyle(fontSize: 12.5, color: colors.textMuted),
          ),
          const SizedBox(height: 12),
          _ThresholdRow(
            label: l10n.thresholdMaxSugar,
            value: thresholds.maxSugarPer100g,
            defaultValue: 22.5,
            min: 2.0,
            max: 40.0,
            onEdit: (v) => ref
                .read(personalThresholdsProvider.notifier)
                .update(thresholds.copyWith(maxSugarPer100g: v)),
          ),
          _ThresholdRow(
            label: l10n.thresholdMaxSalt,
            value: thresholds.maxSaltPer100g,
            defaultValue: 1.5,
            min: 0.2,
            max: 3.0,
            onEdit: (v) => ref
                .read(personalThresholdsProvider.notifier)
                .update(thresholds.copyWith(maxSaltPer100g: v)),
          ),
          _ThresholdRow(
            label: l10n.thresholdMaxSatFat,
            value: thresholds.maxSatFatPer100g,
            defaultValue: 5.0,
            min: 1.0,
            max: 15.0,
            onEdit: (v) => ref
                .read(personalThresholdsProvider.notifier)
                .update(thresholds.copyWith(maxSatFatPer100g: v)),
          ),
          _ThresholdRow(
            label: l10n.thresholdMinFiber,
            value: thresholds.minFiberPer100g,
            defaultValue: 6.0,
            min: 1.0,
            max: 15.0,
            onEdit: (v) => ref
                .read(personalThresholdsProvider.notifier)
                .update(thresholds.copyWith(minFiberPer100g: v)),
          ),
          _ThresholdRow(
            label: l10n.thresholdMinProtein,
            value: thresholds.minProteinPer100g,
            defaultValue: 10.0,
            min: 2.0,
            max: 30.0,
            onEdit: (v) => ref
                .read(personalThresholdsProvider.notifier)
                .update(thresholds.copyWith(minProteinPer100g: v)),
          ),
        ],
      ),
    );
  }
}

class _ThresholdRow extends ConsumerWidget {
  final String label;
  final double? value;
  final double defaultValue;
  final double min;
  final double max;
  final Future<void> Function(double) onEdit;

  const _ThresholdRow({
    required this.label,
    required this.value,
    required this.defaultValue,
    required this.min,
    required this.max,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final active = value ?? defaultValue;
    final isCustom = value != null;
    return Material(
      type: MaterialType.transparency,
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        dense: true,
        title: Text(
          label,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: colors.textPrimary,
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${active.toStringAsFixed(1)} g',
              style: TextStyle(
                fontSize: 13,
                fontWeight: isCustom ? FontWeight.w700 : FontWeight.w500,
                color: isCustom ? colors.primary : colors.textMuted,
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: colors.textMuted,
            ),
          ],
        ),
        onTap: () async {
          if (!ref.read(isPremiumProvider)) {
            GoRouter.maybeOf(context)?.push('/paywall');
            return;
          }
          final picked = await _pickThresholdValue(
            context,
            title: label,
            initial: active,
            min: min,
            max: max,
          );
          if (picked != null) {
            await onEdit(picked);
          }
        },
      ),
    );
  }

  Future<double?> _pickThresholdValue(
    BuildContext context, {
    required String title,
    required double initial,
    required double min,
    required double max,
  }) {
    var current = initial.clamp(min, max);
    final l10n = context.l10n;
    return showDialog<double>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(title),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${current.toStringAsFixed(1)} g / 100 g',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: ctx.colors.primary,
                ),
              ),
              Slider(
                value: current,
                min: min,
                max: max,
                // 0.1 g steps for salt, 0.5 g for the wider ranges.
                divisions: ((max - min) * (max <= 3 ? 10 : 2)).round(),
                onChanged: (v) => setState(() => current = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(
                dialogCtx,
                double.parse(current.toStringAsFixed(1)),
              ),
              child: Text(l10n.saveChanges),
            ),
          ],
        ),
      ),
    );
  }
}

const int _kFreePriorityLimit = 2;

void _toggle(BuildContext context, WidgetRef ref, FitCriterion criterion) {
  final current = ref.read(personalPrioritiesProvider);
  final adding = !current.contains(criterion);
  if (adding &&
      current.length >= _kFreePriorityLimit &&
      !ref.read(isPremiumProvider)) {
    GoRouter.maybeOf(context)?.push('/paywall');
    return;
  }
  ref.read(personalPrioritiesProvider.notifier).toggle(criterion);
  final now = ref.read(personalPrioritiesProvider);
  ref
      .read(analyticsServiceProvider)
      .track(
        FunnelEvents.prioritiesSet,
        props: {
          'criterion': criterion.name,
          'selected': now.contains(criterion),
          'count': now.length,
        },
      );
}

/// Localized (title, description) of a nutrition priority.
(String, String) priorityTexts(AppLocalizations l10n, FitCriterion c) =>
    switch (c) {
      FitCriterion.lowSugar => (
        l10n.priorityLowSugar,
        l10n.priorityLowSugarDesc,
      ),
      FitCriterion.lowSalt => (l10n.priorityLowSalt, l10n.priorityLowSaltDesc),
      FitCriterion.lowSatFat => (
        l10n.priorityLowSatFat,
        l10n.priorityLowSatFatDesc,
      ),
      FitCriterion.highFiber => (
        l10n.priorityHighFiber,
        l10n.priorityHighFiberDesc,
      ),
      FitCriterion.highProtein => (
        l10n.priorityHighProtein,
        l10n.priorityHighProteinDesc,
      ),
      FitCriterion.avoidAdditives => (
        l10n.priorityAvoidAdditives,
        l10n.priorityAvoidAdditivesDesc,
      ),
    };
