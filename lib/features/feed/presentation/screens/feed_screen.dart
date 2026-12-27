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
import '../../../fasting/presentation/widgets/fasting_card.dart';
import '../../../meals/presentation/providers/meal_provider.dart';
import '../../../meals/presentation/widgets/quick_add_meal_card.dart';
import '../../../ramadan/presentation/widgets/ramadan_countdown_card.dart';
import '../../../ramadan/presentation/widgets/ramadan_offer_card.dart';
import '../../../water/presentation/providers/water_provider.dart';
import '../../../water/presentation/widgets/water_card.dart';
import '../../domain/feed_item.dart';
import '../providers/feed_provider.dart';
import '../widgets/feed_summary_strip.dart';
import '../widgets/feed_tile.dart';

/// The landing tab: what the user did, newest first.
class FeedScreen extends ConsumerWidget {
  const FeedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final feed = ref.watch(feedProvider);
    // Premium-only one-shot: push pending local meals + pull cloud meals down.
    ref.watch(mealCloudSyncProvider);
    final locale = Localizations.localeOf(context).toLanguageTag();

    return Scaffold(
      backgroundColor: context.colors.background,
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(mealsProvider);
          ref.invalidate(todayCalorieTotalProvider);
          ref.invalidate(todayActivityProvider);
          ref.invalidate(waterTodayProvider);
          ref.invalidate(feedProvider);
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: CozyHeader(
                title: l10n.feedTitle,
                subtitle: DateFormat.MMMMEEEEd(locale).format(DateTime.now()),
              ),
            ),
            const SliverToBoxAdapter(child: UpdateBanner()),
            // Water stays on top: putting it there is what got more people
            // to log it (measured 2026-12-27).
            _padded(const WaterCard()),
            _padded(const FeedSummaryStrip()),
            _padded(const QuickAddMealCard()),
            _padded(const RamadanOfferCard()),
            _padded(const RamadanCountdownCard()),
            _padded(const FastingCard()),
            ...feed.when(
              skipLoadingOnReload: true,
              data: (days) => days.isEmpty
                  ? [const SliverToBoxAdapter(child: _EmptyFeed())]
                  : [for (final day in days) _DaySliver(day)],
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
            SliverPadding(
              padding: const EdgeInsets.only(top: 12, bottom: 24),
              sliver: SliverToBoxAdapter(
                child: CozyTile(
                  tint: context.colors.cozy.lilac,
                  icon: Icons.menu_book_rounded,
                  title: l10n.mealLogTitle,
                  subtitle: l10n.mealsSubtitle,
                  onTap: () => context.pushNamed(RouteNames.mealLog),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Widget _padded(Widget child) => SliverPadding(
    padding: const EdgeInsets.symmetric(horizontal: 20),
    sliver: SliverToBoxAdapter(
      child: Padding(padding: const EdgeInsets.only(bottom: 10), child: child),
    ),
  );
}

class _DaySliver extends StatelessWidget {
  final FeedDay day;

  const _DaySliver(this.day);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final now = DateTime.now();
    final label = day.date == DateTime(now.year, now.month, now.day)
        ? l10n.todayTitle
        : day.date == DateTime(now.year, now.month, now.day - 1)
        ? l10n.feedYesterday
        : DateFormat.MMMMEEEEd(
            Localizations.localeOf(context).toLanguageTag(),
          ).format(day.date);

    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 10, 20, 8),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: context.colors.textPrimary,
              ),
            ),
          ),
        ),
        SliverList.separated(
          itemCount: day.items.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (_, index) => FeedTile(item: day.items[index]),
        ),
      ],
    );
  }
}

class _EmptyFeed extends StatelessWidget {
  const _EmptyFeed();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(32),
    child: Text(
      context.l10n.feedEmpty,
      textAlign: TextAlign.center,
      style: TextStyle(color: context.colors.textMuted),
    ),
  );
}
