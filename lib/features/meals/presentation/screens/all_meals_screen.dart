import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/router/route_names.dart';
import '../../../../core/analytics/analytics_event.dart';
import '../../../../core/analytics/analytics_provider.dart';
import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../scanner/presentation/providers/scanner_mode_provider.dart';
import '../../domain/entities/meal_entry_entity.dart';
import '../../domain/services/meal_days.dart';
import '../meal_display.dart';
import '../providers/all_meals_provider.dart';
import '../providers/meal_provider.dart';
import '../widgets/meal_sync_banner.dart';
import '../widgets/meal_tile.dart';
import '../../../scanner/presentation/widgets/scan_button.dart';

/// Every logged meal by day, newest first. Older ones load on scroll.
class AllMealsScreen extends ConsumerStatefulWidget {
  const AllMealsScreen({super.key});

  @override
  ConsumerState<AllMealsScreen> createState() => _AllMealsScreenState();
}

class _AllMealsScreenState extends ConsumerState<AllMealsScreen> {
  static const _loadMoreAt = 600.0;

  @override
  void initState() {
    super.initState();
    ref.read(analyticsServiceProvider).track(FunnelEvents.mealLogOpened);
  }

  bool _onScroll(ScrollUpdateNotification scroll) {
    if (scroll.metrics.extentAfter > _loadMoreAt) return false;
    final loaded = ref.read(allMealsProvider).value?.length ?? 0;
    final limit = ref.read(allMealsLimitProvider);
    // Fewer rows than asked for: that was the last page, or the next one is
    // still loading.
    if (loaded == limit) {
      ref.read(allMealsLimitProvider.notifier).state = limit + allMealsPageSize;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // Premium-only one-shot: push pending local meals + pull cloud meals down.
    ref.watch(mealCloudSyncProvider);

    return Scaffold(
      backgroundColor: context.colors.background,
      appBar: AppBar(title: Text(l10n.allMeals)),
      floatingActionButton: ScanButton(mode: 1, heroTag: 'meals'),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(mealsProvider),
        child: NotificationListener<ScrollUpdateNotification>(
          onNotification: _onScroll,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: ref
                .watch(allMealsProvider)
                .when(
                  // The next page or a delete must not drop the list, and the
                  // scroll position with it, for a spinner.
                  skipLoadingOnReload: true,
                  data: (meals) => meals.isEmpty
                      ? const [
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: _EmptyMeals(),
                          ),
                        ]
                      : [
                          // Shown once there's something worth losing to a
                          // lost/reset device.
                          const SliverToBoxAdapter(child: MealSyncBanner()),
                          _MealSliver(groupMealsByDay(meals)),
                          // No nav bar under this page, so the button
                          // sits above the system inset too.
                          SliverToBoxAdapter(
                            child: SizedBox(
                              height:
                                  kScanButtonClearance +
                                  MediaQuery.viewPaddingOf(context).bottom,
                            ),
                          ),
                        ],
                  loading: () => const [
                    SliverFillRemaining(
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  ],
                  error: (_, _) => [
                    SliverFillRemaining(
                      child: Center(child: Text(l10n.mealsLoadError)),
                    ),
                  ],
                ),
          ),
        ),
      ),
    );
  }
}

class _MealSliver extends StatelessWidget {
  /// Day headers and meals in one flat list, so only visible rows are built.
  final List<Object> _rows;

  _MealSliver(List<MealDay> days)
    : _rows = [
        for (final day in days) ...[day.date, ...day.meals],
      ];

  @override
  Widget build(BuildContext context) => SliverList.builder(
    itemCount: _rows.length,
    itemBuilder: (context, index) => switch (_rows[index]) {
      final MealEntryEntity meal => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: MealTile(meal: meal),
      ),
      final row => Padding(
        padding: const EdgeInsets.fromLTRB(24, 10, 24, 8),
        child: Text(
          dayLabel(context, row as DateTime),
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: context.colors.textPrimary,
          ),
        ),
      ),
    },
  );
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
          // Meals are logged by photographing food, not by scanning a
          // barcode — so this opens the scanner already in AI Analysis
          // mode rather than dropping the user on the barcode reader.
          AppButton(
            label: l10n.scanFood,
            icon: Icons.center_focus_strong_rounded,
            expand: false,
            onPressed: () {
              ref.read(pendingScannerModeProvider.notifier).state = 1;
              context.pushNamed(RouteNames.scanner);
            },
          ),
        ],
      ),
    );
  }
}
