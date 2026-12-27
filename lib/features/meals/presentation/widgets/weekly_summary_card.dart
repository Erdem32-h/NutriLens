import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../config/router/route_names.dart';
import '../../../../core/constants/app_links.dart';
import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/services/share_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/cozy_tile.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../profile/presentation/providers/personal_priorities_provider.dart';
import '../../../share/presentation/widgets/weekly_summary_share_card.dart';
import '../../domain/weekly_nutrition_summary.dart';
import '../providers/meal_provider.dart';

/// Deterministic 7-day nutrition summary card on [MealLogScreen].
/// Hidden when no meals were recorded in the last 7 days.
class WeeklySummaryCard extends ConsumerWidget {
  const WeeklySummaryCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final meals = ref.watch(mealsProvider).asData?.value ?? const [];
    final priorities = ref.watch(personalPrioritiesProvider);
    final summary = WeeklyNutritionSummary.compute(
      meals,
      now: DateTime.now(),
      priorities: priorities,
    );
    if (summary == null) return const SizedBox.shrink();

    final colors = context.colors;
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toString();
    final fmt = NumberFormat('#0', locale);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: cozyCardDecoration(
          context,
        ).copyWith(borderRadius: BorderRadius.circular(20)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.insights_rounded, size: 18, color: colors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.weeklySummaryTitle,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: colors.textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  key: const Key('weekly_share_btn'),
                  tooltip: l10n.share,
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    Icons.ios_share_rounded,
                    size: 18,
                    color: colors.primary,
                  ),
                  onPressed: () => _shareWeekly(context, ref, summary, l10n),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: colors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    l10n.weeklySummaryDaysBadge(summary.loggedDays),
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: colors.primary,
                    ),
                  ),
                ),
              ],
            ),
            if (summary.isSparse) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: colors.warning.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  l10n.weeklySummarySparseNote(summary.loggedDays),
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: colors.warning,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                _StatCell(
                  label: l10n.proteinLabel,
                  value: '${fmt.format(summary.avgDailyProtein)} g',
                ),
                const SizedBox(width: 8),
                _StatCell(
                  label: l10n.fiberLabel,
                  value: '${fmt.format(summary.avgDailyFiber)} g',
                ),
                const SizedBox(width: 8),
                _StatCell(
                  label: l10n.sugarLabel,
                  value: '${fmt.format(summary.avgDailySugar)} g',
                ),
              ],
            ),
            if (summary.topSugarMealName != null) ...[
              const SizedBox(height: 10),
              Text(
                l10n.weeklySummaryTopSugar(summary.topSugarMealName!),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: colors.textSecondary,
                ),
              ),
            ],
            for (final insight in summary.insights.take(2)) ...[
              const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Icon(
                      Icons.circle,
                      size: 6,
                      color: insight == WeeklyInsightKind.steadyLogging
                          ? colors.success
                          : colors.primary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _insightText(l10n, insight),
                      style: TextStyle(
                        fontSize: 12.5,
                        color: colors.textSecondary,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                key: const Key('weekly_open_coach_btn'),
                icon: const Icon(Icons.auto_awesome_rounded, size: 16),
                label: Text(l10n.dailyCoachTitle),
                onPressed: () => context.pushNamed(RouteNames.dailyCoach),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _insightText(AppLocalizations l10n, WeeklyInsightKind kind) {
    return switch (kind) {
      WeeklyInsightKind.lowFiber => l10n.weeklyInsightLowFiber,
      WeeklyInsightKind.highSugar => l10n.weeklyInsightHighSugar,
      WeeklyInsightKind.lowProtein => l10n.weeklyInsightLowProtein,
      WeeklyInsightKind.steadyLogging => l10n.weeklyInsightSteady,
    };
  }

  Future<void> _shareWeekly(
    BuildContext context,
    WidgetRef ref,
    WeeklyNutritionSummary summary,
    AppLocalizations l10n,
  ) async {
    try {
      final card = WeeklySummaryShareCard(
        loggedDays: summary.loggedDays,
        totalMeals: summary.totalMeals,
        avgDailyCalories: summary.avgDailyCalories.round(),
        title: l10n.weeklySummaryTitle,
        daysLabel: l10n.weeklySummaryDaysBadge(summary.loggedDays),
        mealsLabel: l10n.weeklySummaryShareMeals(summary.totalMeals),
        avgCaloriesLabel: l10n.weeklySummaryShareAvgKcal,
        footer: l10n.shareScannedWith,
      );
      await ref
          .read(shareServiceProvider)
          .captureAndShare(
            context: context,
            card: card,
            logicalSize: const Size(360, 360),
            pixelRatio: 3.0,
            fileName: 'nutrilens_weekly_summary.png',
            caption: '${l10n.weeklySummaryTitle} • ${AppLinks.shareStoreUrl}',
          );
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.shareFailed)));
      }
    }
  }
}

class _StatCell extends StatelessWidget {
  final String label;
  final String value;

  const _StatCell({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: colors.background,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(fontSize: 11, color: colors.textMuted),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: colors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
