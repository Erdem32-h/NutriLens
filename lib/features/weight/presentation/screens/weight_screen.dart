import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/services/calorie_target_calculator.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../profile/presentation/providers/user_metrics_provider.dart';
import '../../domain/weight_entry.dart';
import '../../domain/weight_progress.dart';
import '../providers/weight_provider.dart';
import '../weight_actions.dart';
import '../widgets/adaptive_calorie_card.dart';
import '../widgets/weight_chart.dart';
import '../widgets/weight_goal_progress.dart';

const _chartDays = 90;

class WeightScreen extends ConsumerWidget {
  const WeightScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final l10n = context.l10n;
    final metrics = ref.watch(userMetricsProvider).value;
    final entries =
        ref.watch(weightEntriesProvider).value ?? const <WeightEntry>[];
    final now = ref.watch(weightClockProvider)();

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        title: Text(l10n.weightTitle),
        backgroundColor: Colors.transparent,
      ),
      body: metrics == null
          ? const SizedBox.shrink()
          : CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  sliver: SliverList.list(
                    children: [
                      _Summary(
                        weightKg: metrics.weightKg,
                        targetKg: metrics.targetWeightKg,
                        heightCm: metrics.heightCm,
                        entries: entries,
                        now: now,
                      ),
                      const SizedBox(height: 16),
                      const AdaptiveCalorieCard(),
                      const SizedBox(height: 20),
                      _ChartSection(
                        entries: weightEntriesSince(entries, now, _chartDays),
                        targetKg: metrics.targetWeightKg,
                      ),
                      const SizedBox(height: 16),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(l10n.weightReminderSwitch),
                        subtitle: Text(l10n.weightReminderSchedule),
                        value: ref.watch(weightReminderEnabledProvider),
                        onChanged: (value) =>
                            setWeightReminder(context, ref, value),
                      ),
                      const SizedBox(height: 16),
                      _SectionTitle(l10n.weightHistory),
                    ],
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                  sliver: SliverList.builder(
                    itemCount: entries.length,
                    itemBuilder: (context, index) => _HistoryTile(
                      entry: entries[entries.length - 1 - index],
                      canDelete: entries.length > 1,
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.w700,
      color: context.colors.textPrimary,
    ),
  );
}

class _Summary extends ConsumerWidget {
  final double weightKg;
  final double? targetKg;
  final int heightCm;
  final List<WeightEntry> entries;
  final DateTime now;

  const _Summary({
    required this.weightKg,
    required this.targetKg,
    required this.heightCm,
    required this.entries,
    required this.now,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final l10n = context.l10n;
    final target = targetKg;
    final progress = weightProgress(entries, target);
    final change = weightChange(entries, now);
    final muted = TextStyle(fontSize: 14, color: colors.textSecondary);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.weightValue(formatKg(context, weightKg)),
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  color: colors.textPrimary,
                ),
              ),
            ),
            FilledButton.icon(
              onPressed: () => logWeight(
                context,
                ref,
                currentKg: weightKg,
                source: 'screen',
              ),
              icon: const Icon(Icons.add_rounded),
              label: Text(l10n.weightAdd),
            ),
          ],
        ),
        if (change != null)
          Text(
            l10n.weightLast30Days(formatKgChange(context, change)),
            style: muted,
          ),
        if (progress != null) ...[
          const SizedBox(height: 16),
          WeightGoalProgress(progress: progress),
        ],
        const SizedBox(height: 4),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          children: [
            if (target != null)
              Text(
                l10n.weightGoalValue(formatKg(context, target)),
                style: muted,
              ),
            TextButton(
              onPressed: () =>
                  editWeightTarget(context, ref, targetKg: targetKg),
              child: Text(
                target == null ? l10n.weightSetGoal : l10n.weightChangeGoal,
              ),
            ),
          ],
        ),
        if (target != null &&
            target < weightKg &&
            ref.watch(healthRestrictedProvider))
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(l10n.healthSafetyCalorieNote, style: muted),
          )
        else if (target != null &&
            target < weightKg &&
            isBelowHealthyRange(heightCm: heightCm, weightKg: target))
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(l10n.weightLowGoalNote, style: muted),
          ),
      ],
    );
  }
}

class _ChartSection extends StatelessWidget {
  final List<WeightEntry> entries;
  final double? targetKg;

  const _ChartSection({required this.entries, required this.targetKg});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(l10n.weightLast90Days),
        const SizedBox(height: 12),
        if (entries.length < 2)
          Text(
            l10n.weightChartEmpty,
            style: TextStyle(fontSize: 14, color: context.colors.textSecondary),
          )
        else
          WeightChart(entries: entries, targetKg: targetKg),
      ],
    );
  }
}

class _HistoryTile extends ConsumerWidget {
  final WeightEntry entry;
  final bool canDelete;

  const _HistoryTile({required this.entry, required this.canDelete});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(l10n.weightValue(formatKg(context, entry.weightKg))),
      subtitle: Text(
        DateFormat.yMMMMd(locale).format(DateTime.parse(entry.day)),
      ),
      trailing: const Icon(Icons.edit_outlined, size: 20),
      onTap: () => editWeight(context, ref, entry, canDelete: canDelete),
    );
  }
}
