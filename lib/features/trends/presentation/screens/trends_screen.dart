import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../config/router/route_names.dart';
import '../../../../core/analytics/analytics_event.dart';
import '../../../../core/analytics/analytics_provider.dart';
import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/cozy_header.dart';
import '../../../../core/widgets/cozy_tile.dart';
import '../../../activity/presentation/providers/activity_provider.dart';
import '../../../activity/presentation/widgets/health_trend_card.dart';
import '../../../activity/presentation/widgets/workout_summary_card.dart';
import '../../../feed/presentation/widgets/status_bar_scrim.dart';
import '../../../meals/domain/entities/calorie_chart_data.dart';
import '../../../meals/presentation/providers/meal_chart_provider.dart';
import '../../../meals/presentation/providers/meal_provider.dart';
import '../../../meals/presentation/widgets/calorie_insights.dart';
import '../../../meals/presentation/widgets/calorie_period_selector.dart';
import '../../../meals/presentation/widgets/weekly_summary_card.dart';
import '../../../nutrient_guide/presentation/widgets/nutrient_guide_entry_tile.dart';
import '../../../profile/presentation/providers/user_metrics_provider.dart';
import '../../../profile/presentation/screens/metrics_wizard_screen.dart';
import '../../../water/presentation/providers/water_provider.dart';
import '../../../weight/domain/weight_progress.dart';
import '../../../weight/presentation/providers/weight_provider.dart';
import '../../../weight/presentation/weight_actions.dart';
import '../providers/trends_provider.dart';
import '../widgets/trend_stat_card.dart';

/// How the picked week, month or year went. Today lives on the feed.
class TrendsScreen extends ConsumerStatefulWidget {
  const TrendsScreen({super.key});

  @override
  ConsumerState<TrendsScreen> createState() => _TrendsScreenState();
}

class _TrendsScreenState extends ConsumerState<TrendsScreen> {
  @override
  void initState() {
    super.initState();
    ref.read(analyticsServiceProvider).track(FunnelEvents.trendsOpened);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final isCurrentWeek =
        ref.watch(caloriePeriodProvider) == CaloriePeriod.week &&
        ref.watch(calorieOffsetProvider) == 0;
    final hasMeals = ref.watch(mealsProvider).value?.isNotEmpty ?? false;

    return Scaffold(
      backgroundColor: colors.background,
      body: StatusBarScrim(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(mealsProvider);
            ref.invalidate(calorieChartDataProvider);
            ref.invalidate(waterTodayProvider);
            ref.invalidate(userMetricsProvider);
            ref.invalidate(weightEntriesProvider);
            refreshHealth(ref.invalidate);
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              CozyHeader(title: l10n.trendsTitle),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    CaloriePeriodSelector(),
                    SizedBox(height: 8),
                    CalorieInsights(),
                    SizedBox(height: 14),
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: _WaterStat()),
                          SizedBox(width: 12),
                          Expanded(child: _WeightStat()),
                        ],
                      ),
                    ),
                    SizedBox(height: 14),
                    _Health(),
                    SizedBox(height: 14),
                  ],
                ),
              ),
              if (isCurrentWeek) const WeeklySummaryCard(),
              if (hasMeals) ...[
                // CozyTile carries its own 20px side margin.
                CozyTile(
                  tint: colors.cozy.lilac,
                  icon: Icons.picture_as_pdf_rounded,
                  title: l10n.dietReportTitle,
                  subtitle: l10n.dietReportSubtitle,
                  onTap: () => context.pushNamed(RouteNames.dietReport),
                ),
                const SizedBox(height: 12),
              ],
              const NutrientGuideEntryTile(),
            ],
          ),
        ),
      ),
    );
  }
}

class _Health extends ConsumerWidget {
  const _Health();

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      ref.watch(activityConnectedProvider)
      ? const Column(children: [HealthTrendCard(), WorkoutSummaryCard()])
      : const HealthConnectCard();
}

class _WaterStat extends ConsumerWidget {
  const _WaterStat();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final average = ref.watch(periodWaterAverageProvider);
    final glasses = average.value;
    final format = NumberFormat(
      '#0.#',
      Localizations.localeOf(context).toLanguageTag(),
    );

    return TrendStatCard(
      tint: context.colors.cozy.sky,
      icon: Icons.water_drop_outlined,
      title: l10n.waterTitle,
      value: glasses == null
          ? '–'
          : l10n.trendsWaterValue(format.format(glasses)),
      caption: average.hasError
          ? l10n.authErrorGeneric
          : glasses != null
          ? l10n.calorieCardAverageDaily
          : average.hasValue
          ? l10n.trendsNoRecord
          : null,
      onTap: () => context.pushNamed(RouteNames.water),
    );
  }
}

class _WeightStat extends ConsumerWidget {
  const _WeightStat();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final metricsAsync = ref.watch(userMetricsProvider);
    final entriesAsync = ref.watch(weightEntriesProvider);
    final range = ref.watch(trendsRangeProvider);
    final metrics = metricsAsync.value;
    // The calorie target needs all body metrics, so the first weight goes
    // through the wizard.
    final needsSetup = metricsAsync.hasValue && metrics == null;

    String? caption() {
      if (metricsAsync.hasError || entriesAsync.hasError) {
        return l10n.authErrorGeneric;
      }
      if (needsSetup) return l10n.weightSetupTitle;
      final entries = entriesAsync.value;
      if (entries == null) return null;
      final change = weightChangeBetween(entries, range.start, range.end);
      if (change != null) {
        return l10n.trendsWeightChange(formatKgChange(context, change));
      }
      // One weigh-in is a record, just not a change.
      return weightEntriesBetween(entries, range.start, range.end).isEmpty
          ? l10n.trendsNoRecord
          : null;
    }

    return TrendStatCard(
      tint: context.colors.cozy.mint,
      icon: Icons.monitor_weight_outlined,
      title: l10n.weightTitle,
      value: metrics == null
          ? '–'
          : l10n.weightValue(formatKg(context, metrics.weightKg)),
      caption: caption(),
      onTap: () => needsSetup
          ? Navigator.of(context, rootNavigator: true).push(
              MaterialPageRoute<void>(
                builder: (_) => const MetricsWizardScreen(),
              ),
            )
          : context.pushNamed(RouteNames.weight),
    );
  }
}
