import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../config/router/route_names.dart';
import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/cozy_header.dart';
import '../../../../core/widgets/cozy_tile.dart';
import '../../../../core/widgets/update_banner.dart';
import '../../../activity/presentation/providers/activity_provider.dart';
import '../providers/meal_chart_provider.dart';
import '../providers/meal_provider.dart';
import '../widgets/calorie_insights.dart';
import '../widgets/calorie_period_selector.dart';
import '../widgets/meal_tile.dart';
import '../widgets/meal_sync_banner.dart';
import '../widgets/quick_add_meal_card.dart';
import '../widgets/weekly_summary_card.dart';
import '../../../fasting/presentation/widgets/fasting_card.dart';
import '../../../feed/presentation/widgets/status_bar_scrim.dart';
import '../../../feed/presentation/widgets/today_card.dart';
import '../../../nutrient_guide/presentation/widgets/nutrient_guide_entry_tile.dart';
import '../../../ramadan/presentation/widgets/ramadan_countdown_card.dart';
import '../../../ramadan/presentation/widgets/ramadan_offer_card.dart';
import '../../../scanner/presentation/widgets/scan_button.dart';
import '../../../water/presentation/providers/water_provider.dart';
import '../../../water/presentation/widgets/water_card.dart';
import '../../../weight/presentation/widgets/weight_card.dart';

/// The "My meals" tab: today, the charts and the latest meals on one page.
class MealsScreen extends ConsumerWidget {
  const MealsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final mealsAsync = ref.watch(mealsProvider);
    // Premium-only one-shot: push pending local meals + pull cloud meals down.
    ref.watch(mealCloudSyncProvider);

    return Scaffold(
      backgroundColor: colors.background,
      floatingActionButton: ScanButton(mode: 1, heroTag: 'my-meals'),
      body: StatusBarScrim(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(mealsProvider);
            ref.invalidate(calorieChartDataProvider);
            ref.invalidate(todayCalorieTotalProvider);
            ref.invalidate(waterTodayProvider);
            refreshHealth(ref.invalidate);
          },
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              // Scrolls with the content rather than pinning: this tab's
              // payload is a chart plus a long list, and a fixed header would
              // eat the top third of a short phone before the first meal.
              SliverToBoxAdapter(
                child: CozyHeader(
                  title: context.l10n.myMeals,
                  subtitle: context.l10n.mealsSubtitle,
                ),
              ),
              const SliverToBoxAdapter(child: UpdateBanner()),
              // "Today" first: water sits full-width on top (highest-frequency
              // habit), followed immediately by today's meal/calorie summary.
              const SliverToBoxAdapter(child: _TodayHeading()),
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(20, 0, 20, 10),
                  child: WaterCard(),
                ),
              ),
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(20, 0, 20, 16),
                  child: TodayCard(),
                ),
              ),
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(20, 0, 20, 16),
                  child: QuickAddMealCard(),
                ),
              ),
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: WeightCard(),
                ),
              ),
              // CozyTile carries its own 20px side margin.
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: NutrientGuideEntryTile(),
                ),
              ),
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(20, 0, 20, 18),
                  child: Column(
                    children: [
                      CaloriePeriodSelector(),
                      SizedBox(height: 8),
                      CalorieInsights(),
                    ],
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: WeeklySummaryCard()),
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(20, 0, 20, 0),
                  child: RamadanOfferCard(),
                ),
              ),
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(20, 0, 20, 0),
                  child: RamadanCountdownCard(),
                ),
              ),
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(20, 0, 20, 0),
                  child: FastingCard(),
                ),
              ),
              mealsAsync.when(
                data: (meals) {
                  if (meals.isEmpty) {
                    return const SliverFillRemaining(
                      hasScrollBody: false,
                      child: _EmptyMeals(),
                    );
                  }
                  // Shown once there's something worth losing to a lost/reset
                  // device — an empty list has nothing to sell sync on.
                  return SliverMainAxisGroup(
                    slivers: [
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 12, bottom: 12),
                          child: CozyTile(
                            tint: colors.cozy.lilac,
                            icon: Icons.picture_as_pdf_rounded,
                            title: context.l10n.dietReportTitle,
                            subtitle: context.l10n.dietReportSubtitle,
                            onTap: () =>
                                context.pushNamed(RouteNames.dietReport),
                          ),
                        ),
                      ),
                      const SliverToBoxAdapter(child: MealSyncBanner()),
                      SliverList.separated(
                        itemCount: meals.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(height: 10),
                        itemBuilder: (context, index) =>
                            MealTile(meal: meals[index]),
                      ),
                    ],
                  );
                },
                loading: () => const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, stackTrace) => SliverFillRemaining(
                  child: Center(child: Text(context.l10n.mealsLoadError)),
                ),
              ),
              const SliverToBoxAdapter(
                child: SizedBox(height: kScanButtonClearance),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The chart card above already offers the scan button.
class _EmptyMeals extends StatelessWidget {
  const _EmptyMeals();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.restaurant_menu_rounded,
            size: 64,
            color: colors.textMuted,
          ),
          const SizedBox(height: 16),
          Text(
            l10n.noMealsYet,
            style: TextStyle(
              color: colors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.noMealsHint,
            textAlign: TextAlign.center,
            style: TextStyle(color: colors.textMuted),
          ),
        ],
      ),
    );
  }
}

/// "Bugün · 12 Kasım Perşembe" above the day's water and meal cards.
class _TodayHeading extends StatelessWidget {
  const _TodayHeading();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 20, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(
            context.l10n.todayTitle,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              DateFormat.MMMMEEEEd(locale).format(DateTime.now()),
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13, color: colors.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}
