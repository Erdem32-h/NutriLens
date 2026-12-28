import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/config/drift/app_database.dart';
import 'package:nutrilens/core/providers/locale_provider.dart';
import 'package:nutrilens/core/session/app_session.dart';
import 'package:nutrilens/core/theme/app_theme.dart';
import 'package:nutrilens/features/activity/domain/health_data.dart';
import 'package:nutrilens/features/activity/presentation/providers/activity_provider.dart';
import 'package:nutrilens/features/activity/presentation/widgets/health_chart.dart';
import 'package:nutrilens/features/activity/presentation/widgets/health_trend_card.dart';
import 'package:nutrilens/features/activity/presentation/widgets/workout_summary_card.dart';
import 'package:nutrilens/features/meals/domain/entities/calorie_chart_data.dart';
import 'package:nutrilens/features/meals/presentation/providers/meal_chart_provider.dart';
import 'package:nutrilens/features/product/presentation/providers/product_provider.dart';
import 'package:nutrilens/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_health_data_service.dart';

void main() {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);

  /// [weekday] (1 = Monday) of last week.
  DateTime lastWeek(int weekday, [int hour = 0]) =>
      DateTime(now.year, now.month, now.day - now.weekday - 7 + weekday, hour);

  Future<ProviderContainer> pump(
    WidgetTester tester,
    FakeHealthDataService health, {
    TargetPlatform platform = TargetPlatform.android,
    Locale locale = const Locale('tr'),
    double textScale = 1,
    int offset = 1,
    CaloriePeriod period = CaloriePeriod.week,
  }) async {
    SharedPreferences.setMockInitialValues({'activity_health_connected': true});
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          effectiveUserIdProvider.overrideWithValue('user-1'),
          sharedPreferencesProvider.overrideWithValue(prefs),
          healthDataServiceProvider.overrideWithValue(health),
          caloriePeriodProvider.overrideWith((_) => period),
          calorieOffsetProvider.overrideWith((_) => offset),
        ],
        child: MaterialApp(
          theme: AppTheme.light.copyWith(platform: platform),
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: const Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [HealthTrendCard(), WorkoutSummaryCard()],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(
      tester.element(find.byType(HealthTrendCard)),
    );
  }

  Future<void> pick(WidgetTester tester, String chip) async {
    await tester.tap(find.widgetWithText(ChoiceChip, chip));
    await tester.pumpAndSettle();
  }

  /// Something for every button.
  Map<HealthMetric, DailyValues> everything() => {
    HealthMetric.steps: {lastWeek(1): 6000, lastWeek(2): 8360},
    HealthMetric.activeKcal: {lastWeek(1): 320},
    HealthMetric.sleep: {lastWeek(1): 424, lastWeek(2): 444},
    HealthMetric.restingHeartRate: {lastWeek(1): 58, lastWeek(3): 60},
    HealthMetric.hrv: {lastWeek(1): 45},
  };

  testWidgets('each button shows its average and what to know about it', (
    tester,
  ) async {
    await pump(tester, FakeHealthDataService(daily: everything()));
    expect(find.text('7.180'), findsOneWidget);
    expect(find.text('Bugün ortalamaya girmez, gün bitmedi.'), findsOneWidget);

    await pick(tester, 'Kalori');
    expect(find.text('320 kcal'), findsOneWidget);
    expect(find.textContaining('Yemek bütçesine eklenmez'), findsOneWidget);

    await pick(tester, 'Uyku');
    expect(find.text('7 sa 14 dk'), findsOneWidget);
    expect(find.text('Gece, uyandığın güne yazılır.'), findsOneWidget);

    await pick(tester, 'Nabız');
    expect(find.text('59 atım/dk'), findsOneWidget);
    expect(find.textContaining('tıbbi değerlendirme değildir'), findsOneWidget);

    await pick(tester, 'HRV');
    expect(find.text('45 ms'), findsOneWidget);
    expect(find.textContaining('RMSSD'), findsOneWidget);
  });

  testWidgets('an iPhone measures HRV as SDNN', (tester) async {
    await pump(
      tester,
      FakeHealthDataService(daily: everything()),
      platform: TargetPlatform.iOS,
    );
    await pick(tester, 'HRV');
    expect(find.textContaining('SDNN'), findsOneWidget);
  });

  testWidgets('no record in 30 days hides the button; in the period does not', (
    tester,
  ) async {
    await pump(
      tester,
      FakeHealthDataService(
        daily: {
          HealthMetric.steps: {lastWeek(1): 6000},
          HealthMetric.sleep: {today: 430},
        },
      ),
    );
    expect(find.widgetWithText(ChoiceChip, 'HRV'), findsNothing);
    await pick(tester, 'Uyku');
    expect(find.text('–'), findsOneWidget);
    expect(find.text('Bu dönemde kayıt yok'), findsOneWidget);
  });

  testWidgets('without steps the first button that has data is picked', (
    tester,
  ) async {
    await pump(
      tester,
      FakeHealthDataService(
        daily: {
          HealthMetric.sleep: {lastWeek(1): 432},
        },
      ),
    );
    expect(find.text('7 sa 12 dk'), findsOneWidget);
  });

  testWidgets('nothing readable says why that may be', (tester) async {
    await pump(tester, FakeHealthDataService());
    expect(find.textContaining('Okunabilen veri yok'), findsOneWidget);
    expect(find.byType(HealthChart), findsNothing);
  });

  testWidgets('only today walked: no average yet', (tester) async {
    await pump(
      tester,
      FakeHealthDataService(
        daily: {
          HealthMetric.steps: {today: 900},
        },
      ),
      offset: 0,
    );
    expect(find.text('–'), findsOneWidget);
    expect(find.text('Bu dönemde kayıt yok'), findsNothing);
    expect(find.text('Bugün ortalamaya girmez, gün bitmedi.'), findsOneWidget);
  });

  testWidgets('Android can not read what is older than its limit', (
    tester,
  ) async {
    final health = FakeHealthDataService(
      daily: {
        HealthMetric.steps: {today: 900},
      },
    );
    await pump(tester, health, period: CaloriePeriod.month, offset: 3);
    expect(find.text('Daha eski veri okunamıyor.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await pump(
      tester,
      health,
      period: CaloriePeriod.month,
      offset: 3,
      platform: TargetPlatform.iOS,
    );
    expect(find.text('Daha eski veri okunamıyor.'), findsNothing);
    expect(find.text('Bu dönemde kayıt yok'), findsOneWidget);
  });

  testWidgets('changing the period keeps the height of the card', (
    tester,
  ) async {
    final container = await pump(
      tester,
      FakeHealthDataService(daily: everything()),
    );
    final height = tester.getSize(find.byType(HealthTrendCard)).height;
    container.read(calorieOffsetProvider.notifier).state = 2;
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 10));
      expect(tester.getSize(find.byType(HealthTrendCard)).height, height);
    }
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(HealthTrendCard)).height, height);
  });

  group('workouts', () {
    Workout workout(DateTime start, int minutes, [double? meters]) => Workout(
      kind: WorkoutKind.running,
      start: start,
      end: start.add(Duration(minutes: minutes)),
      distanceMeters: meters,
    );

    testWidgets('are counted and added up', (tester) async {
      await pump(
        tester,
        FakeHealthDataService(
          workouts: [
            workout(lastWeek(1, 9), 32, 5240),
            workout(lastWeek(2, 9), 31, 6160),
            workout(lastWeek(3, 9), 45),
          ],
        ),
      );
      expect(find.text('3 antrenman'), findsOneWidget);
      expect(find.text('1 sa 48 dk · 11,4 km'), findsOneWidget);
    });

    testWidgets('none in the period, but some lately', (tester) async {
      await pump(
        tester,
        FakeHealthDataService(
          daily: everything(),
          workouts: [workout(lastWeek(2, 9), 30)],
        ),
        offset: 2,
      );
      expect(
        find.descendant(
          of: find.byType(WorkoutSummaryCard),
          matching: find.text('Bu dönemde kayıt yok'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('while another period loads, nothing is claimed about it', (
      tester,
    ) async {
      final health = FakeHealthDataService(
        daily: everything(),
        workouts: [workout(lastWeek(2, 9), 30)],
      );
      final container = await pump(tester, health);
      expect(find.text('7.180'), findsOneWidget);
      expect(find.text('1 antrenman'), findsOneWidget);

      final reading = Completer<void>();
      health.delay = reading.future;
      container.read(calorieOffsetProvider.notifier).state = 2;
      await tester.pump();
      await tester.pump();
      expect(find.text('7.180'), findsNothing);
      expect(find.text('1 antrenman'), findsNothing);
      expect(find.text('Bu dönemde kayıt yok'), findsNothing);

      reading.complete();
      await tester.pumpAndSettle();
      expect(find.text('Bu dönemde kayıt yok'), findsNWidgets(2));
    });

    testWidgets('refreshing keeps the numbers on screen', (tester) async {
      final health = FakeHealthDataService(daily: everything());
      final container = await pump(tester, health);
      final reading = Completer<void>();
      health.delay = reading.future;
      refreshHealth(container.invalidate);
      await tester.pump();
      await tester.pump();
      expect(find.text('7.180'), findsOneWidget);
      reading.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('too long ago on Android: both cards say so', (tester) async {
      await pump(
        tester,
        FakeHealthDataService(
          daily: everything(),
          workouts: [workout(lastWeek(2, 9), 30)],
        ),
        period: CaloriePeriod.month,
        offset: 3,
      );
      expect(find.text('Daha eski veri okunamıyor.'), findsNWidgets(2));
    });

    testWidgets('none at all leaves no card', (tester) async {
      await pump(tester, FakeHealthDataService(daily: everything()));
      expect(tester.getSize(find.byType(WorkoutSummaryCard)).height, 0);
    });
  });

  for (final locale in const [Locale('tr'), Locale('es'), Locale('ar')]) {
    testWidgets('fits a small screen with large text ($locale)', (
      tester,
    ) async {
      final container = await pump(
        tester,
        FakeHealthDataService(
          daily: everything(),
          workouts: [
            Workout(
              kind: WorkoutKind.running,
              start: lastWeek(1, 9),
              end: lastWeek(1, 11),
              distanceMeters: 21097,
            ),
          ],
        ),
        locale: locale,
        textScale: 1.3,
      );
      for (final metric in HealthMetric.values) {
        container.read(healthTrendMetricProvider.notifier).state = metric;
        for (final period in CaloriePeriod.values) {
          container.read(caloriePeriodProvider.notifier).state = period;
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      }
    });
  }

  test('the chart runs the way the language reads', () {
    expect(chartX(0, 7, 70, rtl: false), 5);
    expect(chartX(6, 7, 70, rtl: false), 65);
    expect(chartX(0, 7, 70, rtl: true), 65);
    expect(chartX(6, 7, 70, rtl: true), 5);
  });
}
