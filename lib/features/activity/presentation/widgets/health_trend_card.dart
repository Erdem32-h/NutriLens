import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart' show StateProvider;
import 'package:intl/intl.dart';

import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/cozy_tokens.dart';
import '../../../../core/widgets/cozy_tile.dart';
import '../../../meals/presentation/providers/meal_chart_provider.dart';
import '../../domain/health_data.dart';
import '../../domain/health_rules.dart';
import '../health_display.dart';
import '../providers/activity_provider.dart';
import 'activity_row.dart';
import 'health_chart.dart';

final healthTrendMetricProvider = StateProvider<HealthMetric>(
  (ref) => HealthMetric.steps,
);

/// The one card shown in place of both health cards before connecting.
class HealthConnectCard extends StatelessWidget {
  const HealthConnectCard({super.key});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: cozyCardDecoration(context),
    child: const HealthConnectRow(),
  );
}

/// One kind of health data over the picked period.
class HealthTrendCard extends ConsumerWidget {
  const HealthTrendCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final colors = context.colors;
    final recent = ref.watch(recentHealthProvider);
    final available = [
      for (final metric in HealthMetric.values)
        if (recent.value?.has(metric) ?? false) metric,
    ];
    final picked = ref.watch(healthTrendMetricProvider);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: cozyCardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.healthTrendTitle,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          if (available.isNotEmpty) ...[
            Wrap(
              spacing: 8,
              children: [
                for (final metric in available)
                  ChoiceChip(
                    label: Text(_chipLabel(context, metric)),
                    // Keeps all five on one line on most phones.
                    showCheckmark: false,
                    labelPadding: const EdgeInsets.symmetric(horizontal: 4),
                    selected:
                        metric ==
                        (available.contains(picked) ? picked : available.first),
                    onSelected: (_) =>
                        ref.read(healthTrendMetricProvider.notifier).state =
                            metric,
                  ),
              ],
            ),
            const SizedBox(height: 8),
            _MetricTrend(available.contains(picked) ? picked : available.first),
          ] else if (recent.isLoading)
            const Center(child: CircularProgressIndicator())
          else
            Text(
              l10n.healthNoData,
              style: TextStyle(fontSize: 12.5, color: colors.textMuted),
            ),
        ],
      ),
    );
  }
}

String _chipLabel(BuildContext context, HealthMetric metric) {
  final l10n = context.l10n;
  return switch (metric) {
    HealthMetric.steps => l10n.healthChipSteps,
    HealthMetric.activeKcal => l10n.healthChipCalories,
    HealthMetric.sleep => l10n.healthChipSleep,
    HealthMetric.restingHeartRate => l10n.healthChipPulse,
    HealthMetric.hrv => l10n.healthChipHrv,
  };
}

class _MetricTrend extends ConsumerWidget {
  final HealthMetric metric;

  const _MetricTrend(this.metric);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final colors = context.colors;
    final period = ref.watch(caloriePeriodProvider);
    final range = ref.watch(trendsRangeProvider);
    final now = ref.watch(activityClockProvider)();
    // The old values stay while another period loads, so nothing jumps.
    final values = ref.watch(periodHealthProvider(metric)).value;
    final average = values == null ? null : periodAverage(metric, values, now);
    final value = average == null ? '–' : _format(context, average);
    final caption = values == null
        ? ''
        : values.isNotEmpty
        ? l10n.calorieCardAverageDaily
        : _isAndroid(context) &&
              !range.end.isAfter(addDays(dayOf(now), 1 - recentHealthDays))
        ? l10n.healthTooOld
        : l10n.trendsNoRecord;
    final muted = TextStyle(fontSize: 12.5, color: colors.textMuted);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: colors.textPrimary,
          ),
        ),
        Text(caption, style: muted),
        const SizedBox(height: 12),
        HealthChart(
          values: healthBuckets(
            metric,
            period,
            range.start,
            values ?? const {},
            now,
          ),
          line:
              metric == HealthMetric.restingHeartRate ||
              metric == HealthMetric.hrv,
          period: period,
          start: range.start,
          color: _tint(colors.cozy).ink,
          semanticsLabel: '${_chipLabel(context, metric)}, $value, $caption',
        ),
        const SizedBox(height: 8),
        Text(
          _note(context),
          style: TextStyle(fontSize: 11, color: colors.textMuted),
        ),
      ],
    );
  }

  static bool _isAndroid(BuildContext context) =>
      Theme.of(context).platform == TargetPlatform.android;

  String _format(BuildContext context, double value) {
    final l10n = context.l10n;
    final whole = NumberFormat.decimalPattern(
      Localizations.localeOf(context).toLanguageTag(),
    ).format(value.round());
    return switch (metric) {
      HealthMetric.steps => whole,
      HealthMetric.activeKcal => l10n.feedKcal(whole),
      HealthMetric.sleep => formatHealthDuration(
        l10n,
        Duration(minutes: value.round()),
      ),
      HealthMetric.restingHeartRate => l10n.healthBpm(whole),
      HealthMetric.hrv => l10n.healthMs(whole),
    };
  }

  String _note(BuildContext context) {
    final l10n = context.l10n;
    return switch (metric) {
      HealthMetric.steps => l10n.healthTodayExcluded,
      HealthMetric.activeKcal => l10n.activityNotAddedNote,
      HealthMetric.sleep => l10n.healthSleepNote,
      HealthMetric.restingHeartRate => l10n.healthInfoOnly,
      // The two phones measure it differently, so the numbers don't compare.
      HealthMetric.hrv => l10n.healthHrvNote(
        _isAndroid(context) ? 'RMSSD' : 'SDNN',
      ),
    };
  }

  CozyTint _tint(CozyPalette cozy) => switch (metric) {
    HealthMetric.steps => cozy.sky,
    HealthMetric.activeKcal => cozy.peach,
    HealthMetric.sleep => cozy.lilac,
    HealthMetric.restingHeartRate => cozy.rose,
    HealthMetric.hrv => cozy.mint,
  };
}
