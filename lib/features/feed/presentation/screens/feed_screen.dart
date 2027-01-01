import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../config/router/route_names.dart';
import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/cozy_header.dart';
import '../../../../core/widgets/update_banner.dart';
import '../../../activity/presentation/providers/activity_provider.dart';
import '../../../breathing/presentation/providers/breathing_provider.dart';
import '../../../breathing/presentation/widgets/breathing_card.dart';
import '../../../fasting/presentation/widgets/fasting_card.dart';
import '../../../meals/presentation/providers/meal_provider.dart';
import '../../../meals/presentation/widgets/quick_add_meal_card.dart';
import '../../../ramadan/presentation/widgets/ramadan_countdown_card.dart';
import '../../../ramadan/presentation/widgets/ramadan_offer_card.dart';
import '../../../scanner/presentation/providers/scanner_mode_provider.dart';
import '../../../water/presentation/providers/water_provider.dart';
import '../../../water/presentation/widgets/water_card.dart';
import '../providers/feed_provider.dart';
import '../widgets/feed_day_card.dart';
import '../widgets/status_bar_scrim.dart';
import '../widgets/today_card.dart';
import '../../../scanner/presentation/widgets/scan_button.dart';

/// The landing tab: what the user did, newest first.
class FeedScreen extends ConsumerWidget {
  const FeedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final feed = ref.watch(feedProvider);
    final now = DateTime.now();
    // Premium-only one-shot: push pending local meals + pull cloud meals down.
    ref.watch(mealCloudSyncProvider);
    final locale = Localizations.localeOf(context).toLanguageTag();

    return Scaffold(
      backgroundColor: context.colors.background,
      floatingActionButton: ScanButton(mode: 1, heroTag: 'feed'),
      body: StatusBarScrim(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(mealsProvider);
            ref.invalidate(todayCalorieTotalProvider);
            refreshHealth(ref.invalidate);
            ref.invalidate(waterTodayProvider);
            ref.invalidate(breathingTodayProvider);
            ref.invalidate(feedProvider);
          },
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: CozyHeader(
                  title: l10n.feedTitle,
                  subtitle: DateFormat.MMMMEEEEd(locale).format(now),
                ),
              ),
              const SliverToBoxAdapter(child: UpdateBanner()),
              // Water stays on top: putting it there is what got more people
              // to log it (measured 2026-12-27).
              _padded(const WaterCard()),
              _padded(const TodayCard()),
              _padded(const QuickAddMealCard()),
              _padded(const BreathingCard()),
              // These three space themselves and are usually absent.
              _padded(const RamadanOfferCard(), bottom: 0),
              _padded(const RamadanCountdownCard(), bottom: 0),
              _padded(const FastingCard(), bottom: 0),
              ...feed.when(
                skipLoadingOnReload: true,
                data: (days) => [
                  // Today is always there, with a hint while it is empty.
                  if (days.isEmpty ||
                      !DateUtils.isSameDay(days.first.date, now))
                    _padded(FeedDayCard(day: (date: now, items: const []))),
                  if (days.isEmpty)
                    const SliverToBoxAdapter(child: _ScanFoodButton()),
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    sliver: SliverList.separated(
                      itemCount: days.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, index) => FeedDayCard(day: days[index]),
                    ),
                  ),
                ],
                loading: () => const [
                  SliverToBoxAdapter(
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ],
                error: (_, _) => [
                  SliverToBoxAdapter(
                    child: Center(child: Text(l10n.mealsLoadError)),
                  ),
                ],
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

  static Widget _padded(Widget child, {double bottom = 10}) => SliverPadding(
    padding: const EdgeInsets.symmetric(horizontal: 20),
    sliver: SliverToBoxAdapter(
      child: Padding(
        padding: EdgeInsets.only(bottom: bottom),
        child: child,
      ),
    ),
  );
}

/// A new user lands here: give them the one thing to tap. Opens the scanner in
/// AI Analysis mode, since meals are logged from photos.
class _ScanFoodButton extends ConsumerWidget {
  const _ScanFoodButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) => Center(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: AppButton(
        key: const ValueKey('feed-scan-food'),
        label: context.l10n.scanFood,
        icon: Icons.center_focus_strong_rounded,
        expand: false,
        onPressed: () {
          ref.read(pendingScannerModeProvider.notifier).state = 1;
          context.pushNamed(RouteNames.scanner);
        },
      ),
    ),
  );
}
