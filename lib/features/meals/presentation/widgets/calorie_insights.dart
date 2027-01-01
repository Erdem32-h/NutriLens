import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/router/route_names.dart';
import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/cozy_tile.dart';
import '../../../profile/presentation/providers/user_metrics_provider.dart';
import '../../../scanner/presentation/providers/scanner_mode_provider.dart';
import '../../domain/entities/calorie_chart_data.dart';
import '../providers/meal_chart_provider.dart';
import '../providers/meal_provider.dart';
import 'calorie_stacked_bar_chart.dart';
import 'macro_balance_card.dart';

/// Calories and macros of the picked period.
class CalorieInsights extends ConsumerWidget {
  const CalorieInsights({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final l10n = context.l10n;
    final chartAsync = ref.watch(calorieChartDataProvider);
    final data = chartAsync.value;
    final neverLogged = ref.watch(mealsProvider).value?.isEmpty ?? false;
    final muted = TextStyle(color: colors.textMuted);

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          decoration: cozyCardDecoration(context),
          child: Column(
            children: [
              chartAsync.when(
                // Sekme/dönem değişiminde provider yeniden yüklenirken önceki
                // grafik ekranda kalmalı: loading dalı grafiği ~40px'lik
                // spinner'a çökertip alttaki kartları zıplatıyor. Spinner
                // yalnızca ilk yüklemede (henüz hiç veri yokken) görünür.
                skipLoadingOnReload: true,
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (_, _) => Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(l10n.mealsLoadError, style: muted),
                ),
                data: (data) => data.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          l10n.calorieChartEmptyPeriod,
                          textAlign: TextAlign.center,
                          style: muted,
                        ),
                      )
                    : _AverageAndChart(data: data),
              ),
              if (neverLogged)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: AppButton(
                    label: l10n.scanFood,
                    icon: Icons.center_focus_strong_rounded,
                    expand: false,
                    onPressed: () {
                      // 1 = AI food analysis, not the barcode reader.
                      ref.read(pendingScannerModeProvider.notifier).state = 1;
                      context.pushNamed(RouteNames.scanner);
                    },
                  ),
                ),
              TextButton.icon(
                onPressed: () => context.pushNamed(RouteNames.mealLog),
                iconAlignment: IconAlignment.end,
                icon: const Icon(Icons.chevron_right_rounded),
                label: Text(l10n.allMeals),
              ),
            ],
          ),
        ),
        if (data != null && !data.isEmpty) ...[
          const SizedBox(height: 14),
          MacroBalanceCard(data: data),
        ],
      ],
    );
  }
}

class _AverageAndChart extends ConsumerWidget {
  final CalorieChartData data;

  const _AverageAndChart({required this.data});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.calorieCardAverageDaily,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: colors.textMuted,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          l10n.feedKcal('${data.avgKcalPerDay.round()}'),
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            color: colors.textPrimary,
          ),
        ),
        const SizedBox(height: 14),
        CalorieStackedBarChart(
          data: data,
          // Yıl görünümü ay toplamına göre kovalar; günlük hedef çizgisi
          // yalnız günlük barlarda (hafta/ay) anlamlı. Ölçü yoksa null.
          targetKcal: data.period == CaloriePeriod.year
              ? null
              : ref.watch(personalDailyCaloriesProvider),
        ),
      ],
    );
  }
}
