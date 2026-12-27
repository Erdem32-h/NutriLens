import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/router/route_names.dart';
import '../../../../core/analytics/analytics_event.dart';
import '../../../../core/analytics/analytics_provider.dart';
import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../activity/presentation/providers/activity_provider.dart';
import '../../../activity/presentation/widgets/activity_card.dart';
import '../../../scanner/presentation/providers/scanner_mode_provider.dart';
import '../providers/meal_provider.dart';
import '../widgets/daily_target_summary.dart';
import '../widgets/meal_sync_banner.dart';
import '../widgets/meal_tile.dart';

/// Today's target and activity, then every logged meal.
class MealLogScreen extends ConsumerStatefulWidget {
  const MealLogScreen({super.key});

  @override
  ConsumerState<MealLogScreen> createState() => _MealLogScreenState();
}

class _MealLogScreenState extends ConsumerState<MealLogScreen> {
  @override
  void initState() {
    super.initState();
    ref.read(analyticsServiceProvider).track(FunnelEvents.mealLogOpened);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final mealsAsync = ref.watch(mealsProvider);
    // Premium-only one-shot: push pending local meals + pull cloud meals down.
    ref.watch(mealCloudSyncProvider);

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(title: Text(context.l10n.mealLogTitle)),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(mealsProvider);
          ref.invalidate(todayCalorieTotalProvider);
          ref.invalidate(todayActivityProvider);
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: DailyTargetSummary(),
              ),
            ),
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: ActivityCard(),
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
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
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
