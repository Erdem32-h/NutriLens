import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/extensions/l10n_extension.dart';
import '../../core/providers/monetization_provider.dart';
import '../../core/services/notification_service.dart';
import '../../core/services/retention_notifications.dart';
import '../../core/session/app_session.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/ad_banner_widget.dart';
import '../activity/presentation/providers/activity_provider.dart';
import '../breathing/presentation/breathing_copy.dart';
import '../breathing/presentation/providers/breathing_provider.dart';
import '../counterfeit/presentation/providers/counterfeit_provider.dart';
import '../fasting/presentation/fasting_actions.dart';
import '../feed/presentation/providers/feed_provider.dart';
import '../fasting/presentation/providers/fasting_provider.dart';
import '../meals/presentation/providers/meal_provider.dart';
import '../profile/presentation/providers/personal_priorities_provider.dart';
import '../ramadan/presentation/providers/ramadan_provider.dart';
import '../ramadan/presentation/ramadan_actions.dart';
import '../water/domain/water_day.dart';
import '../water/presentation/providers/water_provider.dart';
import '../water/presentation/water_actions.dart';
import '../weight/presentation/providers/weight_provider.dart';
import '../weight/presentation/weight_actions.dart';
import 'widgets/nutrilens_nav_bar.dart';

class AppShellScreen extends ConsumerStatefulWidget {
  final Widget child;

  const AppShellScreen({super.key, required this.child});

  @override
  ConsumerState<AppShellScreen> createState() => _AppShellScreenState();
}

class _AppShellScreenState extends ConsumerState<AppShellScreen> {
  AppLifecycleListener? _lifecycle;

  @override
  void initState() {
    super.initState();
    // Pre-load rewarded ad for non-premium scan limit flow.
    // Reading `adServiceProvider` once triggers `loadRewardedAd()`.
    if (!ref.read(isPremiumProvider)) {
      ref.read(adServiceProvider);
    }

    // Re-arm the daily meal reminder on every app launch. Covers the case
    // where a previous day's one-shot already fired (or was never armed,
    // e.g. fresh install) and nothing has rescheduled it since — meal
    // saves handle the "already logged today" side themselves, this is
    // just the catch-up path. Deferred to the first frame so
    // `context.l10n` is guaranteed resolvable.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _ensureDailyReminder();
      _ensureWaterReminders();
      _ensureRamadanState();
      _ensureFastingState();
      _ensureWeightReminders();
      _ensureBreathingReminders();
      _ensureRetentionReminders();
      _checkPastScanCounterfeits();
    });

    // A process kept alive overnight (warm resume, never cold-launched)
    // never re-runs the block above, so the water card would keep showing
    // yesterday's count and reminders would stop re-arming after the first
    // day. Every foreground resume re-reads today/this week and re-arms.
    _lifecycle = AppLifecycleListener(
      onResume: () {
        ref.invalidate(waterTodayProvider);
        ref.invalidate(waterWeekProvider);
        ref.invalidate(breathingTodayProvider);
        refreshHealth(ref.invalidate);
        // "Today" moves while the app sleeps.
        ref.invalidate(mealsProvider);
        ref.invalidate(todayCalorieTotalProvider);
        ref.invalidate(feedProvider);
        _ensureWaterReminders();
        _ensureBreathingReminders();
        _ensureRamadanState();
        _ensureFastingState();
        _ensureRetentionReminders();
      },
    );
  }

  @override
  void dispose() {
    _lifecycle?.dispose();
    super.dispose();
  }

  Future<void> _ensureDailyReminder() async {
    final userId = ref.read(effectiveUserIdProvider);
    if (userId == null) return;
    try {
      final now = DateTime.now();
      final startOfDay = DateTime(now.year, now.month, now.day);
      final meals = await ref
          .read(mealLocalDataSourceProvider)
          .getMealsInRange(userId: userId, from: startOfDay, to: now);
      if (!mounted) return;
      await ref
          .read(notificationServiceProvider)
          .rescheduleDailyReminder(
            mealLoggedToday: meals.isNotEmpty,
            title: context.l10n.mealReminderTitle,
            body: context.l10n.mealReminderBody,
          );
    } catch (e) {
      debugPrint('[AppShell] daily reminder re-arm failed: $e');
    }
  }

  /// Tomorrow's water slots are the only ones armed ahead, so every launch
  /// re-arms them. Disabled or signed-out → cancels. Never throws.
  Future<void> _ensureWaterReminders() async {
    if (!mounted) return;
    await ref
        .read(waterControllerProvider)
        .rescheduleReminders(waterReminderCopy(context.l10n));
  }

  /// Re-arms the weekly weigh-in slots. Disabled or signed-out → cancels.
  /// Never throws.
  Future<void> _ensureWeightReminders() async {
    if (!mounted) return;
    await ref
        .read(weightControllerProvider)
        .rescheduleReminders(weightReminderCopy(context.l10n));
  }

  /// Re-arms the next week of breathing reminders. Disabled or signed-out →
  /// cancels. Never throws.
  Future<void> _ensureBreathingReminders() async {
    if (!mounted) return;
    await ref
        .read(breathingControllerProvider)
        .rescheduleReminders(breathingReminderCopy(context.l10n));
  }

  /// Turns Ramadan mode off once Ramadan has ended, then re-arms sahur/iftar
  /// notifications and re-syncs water reminders onto the iftar window.
  /// Never throws.
  Future<void> _ensureRamadanState() async {
    if (!mounted) return;
    final l10n = context.l10n;
    await ref
        .read(ramadanControllerProvider)
        .onResume(ramadanCopy(l10n), waterReminderCopy(l10n));
  }

  /// Re-arms the intermittent-fasting target notification on launch/resume,
  /// same reasoning as [_ensureRamadanState]. Never throws.
  Future<void> _ensureFastingState() async {
    if (!mounted) return;
    final l10n = context.l10n;
    await ref.read(fastingControllerProvider).onResume(fastingCopy(l10n));
  }

  Future<void> _ensureRetentionReminders() async {
    if (!mounted) return;
    final userId = ref.read(effectiveUserIdProvider);
    if (userId == null) return;
    try {
      final notifications = ref.read(notificationServiceProvider);
      if (!await notifications.notificationsPermitted()) return;
      final now = DateTime.now();
      final summaryAt = nextWeeklySummaryTime(now);
      final weekStart = weeklySummaryWeekStart(summaryAt);
      final meals = await ref
          .read(mealLocalDataSourceProvider)
          .getMealsInRange(userId: userId, from: weekStart, to: now);
      final waterDays = await ref
          .read(waterLocalDataSourceProvider)
          .getRange(
            userId: userId,
            fromDay: waterDayKey(weekStart),
            toDay: waterDayKey(now),
          );
      final totalGlasses = waterDays.fold<int>(0, (s, d) => s + d.glasses);
      if (!mounted) return;
      final l10n = context.l10n;
      if (meals.isEmpty && totalGlasses == 0) {
        // "0 öğün, 0 bardak" özeti gönderme.
        await notifications.cancelWeeklySummary();
      } else {
        await notifications.scheduleWeeklySummary(
          at: summaryAt,
          title: l10n.weeklySummaryNotifTitle,
          body: l10n.weeklySummaryNotifBody(meals.length, totalGlasses),
        );
      }
      await notifications.scheduleDormantReengage(
        at: dormantReengageTime(now),
        title: l10n.dormantReengageTitle,
        body: l10n.dormantReengageBody,
      );
    } catch (e) {
      debugPrint('[AppShell] retention reminders failed: $e');
    }
  }

  Future<void> _checkPastScanCounterfeits() async {
    if (!mounted) return;
    final userId = ref.read(effectiveUserIdProvider);
    if (userId == null) return;
    try {
      final checker = ref.read(pastScanCounterfeitCheckerProvider);
      if (checker == null) return;
      // Without this the check runs against a list that only refreshes when
      // a product page happens to be opened.
      await ref.read(counterfeitRepositoryProvider).syncIfStale();
      if (!mounted) return;
      final result = await checker.check(userId: userId);
      if (!mounted) return;
      ref.invalidate(pastScanCounterfeitAlertsProvider);
      if (result.newMatches.isEmpty) return;
      final notifications = ref.read(notificationServiceProvider);
      if (await notifications.notificationsPermitted() && mounted) {
        final first = result.newMatches.first;
        final label = first.productName ?? first.counterfeit.productName;
        await notifications.showCounterfeitAlert(
          title: context.l10n.pastScanCounterfeitTitle,
          body: context.l10n.pastScanCounterfeitBody(
            label,
            first.counterfeit.brandName,
          ),
        );
      }
      await checker.markNotified(result.newMatches);
    } catch (e) {
      debugPrint('[AppShell] past scan counterfeit check failed: $e');
    }
  }

  // Tab order: 0 feed · 1 my meals · 2 products · 3 trends · 4 profile
  static const _paths = [
    '/meals',
    '/my-meals',
    '/products',
    '/trends',
    '/profile',
  ];

  int _currentIndex(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    for (var i = 0; i < _paths.length; i++) {
      if (location.startsWith(_paths[i])) return i;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(personalPreferencesSyncProvider);
    final currentIndex = _currentIndex(context);
    final l10n = context.l10n;

    return Scaffold(
      backgroundColor: context.colors.background,
      body: Column(
        children: [
          Expanded(child: widget.child),
          const AdBannerWidget(),
        ],
      ),
      bottomNavigationBar: NutriLensNavBar(
        currentIndex: currentIndex,
        onTap: (index) {
          if (index != currentIndex) context.go(_paths[index]);
        },
        feedLabel: l10n.feedTitle,
        mealsLabel: l10n.myMeals,
        productsLabel: l10n.productsTitle,
        trendsLabel: l10n.trendsTitle,
        profileLabel: l10n.profile,
      ),
    );
  }
}
