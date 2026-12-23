import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../config/router/route_names.dart';
import '../../../../core/constants/score_constants.dart';
import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_tap_card.dart';
import '../../../../core/widgets/cozy_header.dart';
import '../../../../core/widgets/cozy_tile.dart';
import '../../../../core/widgets/update_banner.dart';
import '../../../activity/presentation/providers/activity_provider.dart';
import '../../../profile/presentation/providers/user_metrics_provider.dart';
import '../../domain/entities/calorie_chart_data.dart';
import '../../domain/entities/meal_entry_entity.dart';
import '../meal_actions.dart';
import '../meal_display.dart';
import '../providers/meal_chart_provider.dart';
import '../providers/meal_provider.dart';
import '../widgets/calorie_period_selector.dart';
import '../widgets/calorie_stacked_bar_chart.dart';
import '../widgets/macro_balance_card.dart';
import '../widgets/meal_sync_banner.dart';
import '../widgets/daily_nutrient_progress.dart';
import '../widgets/quick_add_meal_card.dart';
import '../widgets/weekly_summary_card.dart';
import '../../../fasting/presentation/widgets/fasting_card.dart';
import '../../../activity/presentation/widgets/activity_card.dart';
import '../../../nutrient_guide/presentation/widgets/nutrient_guide_entry_tile.dart';
import '../../../ramadan/presentation/widgets/ramadan_countdown_card.dart';
import '../../../ramadan/presentation/widgets/ramadan_offer_card.dart';
import '../../../scanner/presentation/providers/scanner_mode_provider.dart';
import '../../../water/presentation/widgets/water_card.dart';
import '../../../weight/presentation/widgets/weight_card.dart';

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
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(mealsProvider);
          ref.invalidate(calorieChartDataProvider);
          ref.invalidate(todayCalorieTotalProvider);
          ref.invalidate(todayActivityProvider);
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
                child: _DailyTargetSummary(),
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
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
                child: _CalorieInsights(),
              ),
            ),
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: ActivityCard(),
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
                          onTap: () => context.pushNamed(RouteNames.dietReport),
                        ),
                      ),
                    ),
                    const SliverToBoxAdapter(child: MealSyncBanner()),
                    SliverList.separated(
                      itemCount: meals.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 10),
                      itemBuilder: (context, index) =>
                          _MealTile(meal: meals[index]),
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
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        ),
      ),
    );
  }
}

class _MealTile extends ConsumerWidget {
  final MealEntryEntity meal;

  const _MealTile({required this.meal});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final l10n = context.l10n;
    final time = DateFormat(
      'dd MMM HH:mm',
      Localizations.localeOf(context).toString(),
    ).format(meal.capturedAt);
    final shownHp = meal.hpScore != null
        ? ScoreConstants.displayHp(meal.hpScore!)
        : null;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: AppTapCard(
        onTap: () => context.pushNamed(RouteNames.mealDetail, extra: meal),
        onLongPress: () =>
            confirmAndDeleteMeal(context: context, ref: ref, meal: meal),
        semanticLabel: displayMealName(l10n, meal),
        borderRadius: BorderRadius.circular(24),
        decoration: cozyCardDecoration(context),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 72,
                  height: 72,
                  child: meal.photoThumbnailPath != null
                      ? Image.file(
                          File(meal.photoThumbnailPath!),
                          fit: BoxFit.cover,
                          cacheWidth: 216,
                          errorBuilder: (context, error, stackTrace) =>
                              _thumbFallback(colors),
                        )
                      : _thumbFallback(colors),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayMealName(l10n, meal),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${displayMealBrand(l10n, meal.brand)} • $time',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: colors.textMuted, fontSize: 12),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _Pill(text: '${meal.calories.round()} kcal'),
                        if (shownHp != null)
                          _Pill(
                            text: '${context.l10n.scoreLabel} $shownHp/100',
                          ),
                        if (meal.confidence != null)
                          _Pill(text: '%${(meal.confidence! * 100).round()}'),
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, size: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _thumbFallback(AppColorsExtension colors) {
    return Container(
      color: colors.surface,
      child: Icon(Icons.restaurant_rounded, color: colors.textMuted),
    );
  }
}

class _Pill extends StatelessWidget {
  final String text;

  const _Pill({required this.text});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: colors.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: colors.primary,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _EmptyMeals extends ConsumerWidget {
  const _EmptyMeals();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
          const SizedBox(height: 28),
          // This is the landing screen on every launch, so for a new
          // user it is the first thing they see — previously an icon
          // and two lines of text with nothing to tap. Send them to
          // the one action the whole app is built around.
          // Meals are logged by photographing food, not by scanning a
          // barcode — so this opens the scanner already in AI Analysis
          // mode rather than dropping the user on the barcode reader.
          AppButton(
            label: l10n.scanFood,
            icon: Icons.center_focus_strong_rounded,
            expand: false,
            onPressed: () {
              ref.read(pendingScannerModeProvider.notifier).state = 1;
              context.goNamed(RouteNames.scanner);
            },
          ),
        ],
      ),
    );
  }
}

class _CalorieInsights extends ConsumerWidget {
  const _CalorieInsights();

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

/// Günün toplam alınan kalorisi / günlük hedef özeti — sol dairesel ilerleme
/// halkası + sağ özet ve hızlı tarama aksiyonu.
class _DailyTargetSummary extends ConsumerWidget {
  const _DailyTargetSummary();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final l10n = context.l10n;
    final totalAsync = ref.watch(todayCalorieTotalProvider);
    final target = ref.watch(dailyCalorieTargetProvider);
    final meals = ref.watch(mealsProvider).value ?? const <MealEntryEntity>[];
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final todaysMeals = meals
        .where((m) => !m.capturedAt.isBefore(startOfDay))
        .toList();
    final mealsToday = todaysMeals.length;
    final hasEarlierMeals = meals.length > mealsToday;

    return totalAsync.when(
      data: (total) {
        final consumed = total.round();
        final over = consumed - target;
        final progress = target <= 0 ? 0.0 : (total / target).clamp(0.0, 1.0);
        final ringColor = over > 0 ? colors.error : colors.primary;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: cozyCardDecoration(context),
              child: Column(
                children: [
                  Row(
                    children: [
                      SizedBox(
                        width: 72,
                        height: 72,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            SizedBox.expand(
                              child: CustomPaint(
                                painter: _CalorieRingPainter(
                                  progress: progress,
                                  activeColor: ringColor,
                                  trackColor: colors.border.withValues(
                                    alpha: 0.35,
                                  ),
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  '$consumed',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: colors.textPrimary,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    l10n.todayMealCount(mealsToday),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: colors.textPrimary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: ringColor.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    l10n.dailyCalorieSummary(consumed, target),
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: ringColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (over > 0) ...[
                              const SizedBox(height: 6),
                              Text(
                                l10n.dailyCalorieOver(over),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: colors.error,
                                ),
                              ),
                            ],
                            if (mealsToday == 0 && hasEarlierMeals) ...[
                              const SizedBox(height: 8),
                              FilledButton.tonalIcon(
                                key: const ValueKey('today-add-meal'),
                                style: FilledButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                ),
                                onPressed: () {
                                  ref
                                          .read(
                                            pendingScannerModeProvider.notifier,
                                          )
                                          .state =
                                      1;
                                  context.goNamed(RouteNames.scanner);
                                },
                                icon: const Icon(
                                  Icons.center_focus_strong_rounded,
                                  size: 16,
                                ),
                                label: Text(l10n.scanFood),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  DailyNutrientProgress(meals: todaysMeals),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                l10n.metricsMedicalDisclaimer,
                style: TextStyle(fontSize: 11, color: colors.textMuted),
              ),
            ),
          ],
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (error, stackTrace) => const SizedBox.shrink(),
    );
  }
}

class _CalorieRingPainter extends CustomPainter {
  final double progress;
  final Color activeColor;
  final Color trackColor;

  _CalorieRingPainter({
    required this.progress,
    required this.activeColor,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 8.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    canvas.drawCircle(center, radius, trackPaint);

    if (progress > 0.001) {
      final activePaint = Paint()
        ..color = activeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * progress.clamp(0.0, 1.0),
        false,
        activePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CalorieRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.activeColor != activeColor ||
      oldDelegate.trackColor != trackColor;
}
