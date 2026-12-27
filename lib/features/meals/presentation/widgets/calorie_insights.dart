import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../profile/presentation/providers/user_metrics_provider.dart';
import '../../domain/entities/calorie_chart_data.dart';
import '../providers/meal_chart_provider.dart';
import 'calorie_period_selector.dart';
import 'calorie_stacked_bar_chart.dart';
import 'macro_balance_card.dart';

class CalorieInsights extends ConsumerWidget {
  const CalorieInsights({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final chartAsync = ref.watch(calorieChartDataProvider);

    return Column(
      children: [
        const CaloriePeriodSelector(),
        const SizedBox(height: 14),
        chartAsync.when(
          // Sekme/dönem değişiminde provider yeniden yüklenirken önceki
          // grafik ekranda kalmalı: loading dalı grafiği ~40px'lik
          // spinner'a çökertip alttaki öğün listesini zıplatıyor. Spinner
          // yalnızca ilk yüklemede (henüz hiç veri yokken) görünür.
          skipLoadingOnReload: true,
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (error, stackTrace) => Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: colors.surfaceCard,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Center(
              child: Text(
                context.l10n.mealsLoadError,
                style: TextStyle(color: colors.textMuted),
              ),
            ),
          ),
          data: (data) {
            if (data.isEmpty) {
              return Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: colors.surfaceCard,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Center(
                  child: Text(
                    context.l10n.calorieChartEmptyPeriod,
                    style: TextStyle(color: colors.textMuted),
                  ),
                ),
              );
            }
            return Column(
              children: [
                CalorieStackedBarChart(
                  data: data,
                  // Yalnızca günlük kova (hafta/ay) barlarında hedef çizgisi
                  // anlamlıdır: gün görünümü öğün tipine göre, yıl görünümü
                  // ay toplamına göre kovalar — ikisinde de günlük hedef
                  // çizgisi anlamsız olur. Metrics yoksa null: hiçbir
                  // no-metrics kullanıcı çizgi/rescale görmez (bkz. widget
                  // dokstring'i).
                  targetKcal:
                      (data.period == CaloriePeriod.week ||
                          data.period == CaloriePeriod.month)
                      ? ref.watch(personalDailyCaloriesProvider)
                      : null,
                ),
                const SizedBox(height: 14),
                MacroBalanceCard(data: data),
              ],
            );
          },
        ),
      ],
    );
  }
}
