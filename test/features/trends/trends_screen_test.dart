import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nutrilens/config/drift/app_database.dart';
import 'package:nutrilens/config/router/route_names.dart';
import 'package:nutrilens/core/analytics/analytics_event.dart';
import 'package:nutrilens/core/analytics/analytics_provider.dart';
import 'package:nutrilens/core/providers/locale_provider.dart';
import 'package:nutrilens/core/providers/monetization_provider.dart';
import 'package:nutrilens/core/session/app_session.dart';
import 'package:nutrilens/core/theme/app_theme.dart';
import 'package:nutrilens/features/activity/domain/health_data.dart';
import 'package:nutrilens/features/activity/presentation/providers/activity_provider.dart';
import 'package:nutrilens/features/activity/presentation/widgets/health_chart.dart';
import 'package:nutrilens/features/auth/presentation/providers/auth_provider.dart';
import 'package:nutrilens/features/meals/data/datasources/meal_local_datasource.dart';
import 'package:nutrilens/features/meals/domain/entities/calorie_chart_data.dart';
import 'package:nutrilens/features/meals/domain/entities/meal_entry_entity.dart';
import 'package:nutrilens/features/meals/presentation/providers/meal_chart_provider.dart';
import 'package:nutrilens/features/meals/presentation/widgets/calorie_stacked_bar_chart.dart';
import 'package:nutrilens/features/meals/presentation/widgets/weekly_summary_card.dart';
import 'package:nutrilens/features/product/domain/entities/nutriments_entity.dart';
import 'package:nutrilens/features/product/presentation/providers/product_provider.dart';
import 'package:nutrilens/features/profile/presentation/providers/user_metrics_provider.dart';
import 'package:nutrilens/features/trends/presentation/screens/trends_screen.dart';
import 'package:nutrilens/features/water/data/datasources/water_local_datasource.dart';
import 'package:nutrilens/features/water/domain/water_day.dart';
import 'package:nutrilens/features/water/presentation/providers/water_provider.dart';
import 'package:nutrilens/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../activity/fake_health_data_service.dart';
import '../water/water_widget_harness.dart' show RecordingAnalytics;

MealEntryEntity meal(String id, DateTime at, {double kcal = 400}) =>
    MealEntryEntity(
      id: id,
      userId: 'user-1',
      mealName: 'Kahvaltı',
      brand: 'Ev yapımı',
      mealType: MealType.breakfast,
      capturedAt: at,
      ingredientsText: 'Yumurta',
      nutriments: const NutrimentsEntity(energyKcal: 400, proteins: 20),
      calories: kcal,
      aiRawJson: '{}',
    );

void main() {
  late AppDatabase db;
  late RecordingAnalytics analytics;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    analytics = RecordingAnalytics();
  });
  tearDown(() => db.close());

  Future<ProviderContainer> pump(
    WidgetTester tester, {
    int? personalTarget,
    Locale locale = const Locale('tr'),
    Size size = const Size(400, 1800),
    double textScale = 1,
    FakeHealthDataService? health,
  }) async {
    SharedPreferences.setMockInitialValues({
      if (health != null) 'activity_health_connected': true,
    });
    final prefs = await SharedPreferences.getInstance();
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    GoRoute stub(String name) => GoRoute(
      path: '/$name',
      name: name,
      builder: (_, _) => Text('route:$name'),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          effectiveUserIdProvider.overrideWithValue('user-1'),
          currentUserProvider.overrideWithValue(null),
          isPremiumProvider.overrideWithValue(false),
          sharedPreferencesProvider.overrideWithValue(prefs),
          analyticsServiceProvider.overrideWithValue(analytics),
          if (health != null)
            healthDataServiceProvider.overrideWithValue(health),
          if (personalTarget != null)
            personalDailyCaloriesProvider.overrideWithValue(personalTarget),
        ],
        child: MaterialApp.router(
          theme: AppTheme.light,
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: GoRouter(
            routes: [
              GoRoute(path: '/', builder: (_, _) => const TrendsScreen()),
              stub(RouteNames.mealLog),
              stub(RouteNames.water),
              stub(RouteNames.weight),
              stub(RouteNames.scanner),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(tester.element(find.byType(TrendsScreen)));
  }

  DateTime daysAgo(int days) {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day - days, 12);
  }

  /// Noon on [weekday] (1 = Monday) of last week.
  DateTime lastWeek(int weekday) =>
      daysAgo(DateTime.now().weekday - 1 + 7 - (weekday - 1));

  Future<void> save(MealEntryEntity entry) =>
      MealLocalDataSourceImpl(db).saveMeal(entry);

  testWidgets('Hafta, Ay, Yıl var; Gün yok', (tester) async {
    await pump(tester);

    for (final period in ['Hafta', 'Ay', 'Yıl']) {
      expect(find.text(period), findsOneWidget);
    }
    expect(find.text('Gün'), findsNothing);
  });

  testWidgets('kalori ortalaması boş günü saymaz', (tester) async {
    await save(meal('a', lastWeek(1)));
    await save(meal('b', lastWeek(3), kcal: 800));
    final container = await pump(tester);

    container.read(calorieOffsetProvider.notifier).state = 1;
    await tester.pumpAndSettle();

    expect(find.text('600 kcal'), findsOneWidget);
    expect(find.text('Günlük ortalama'), findsWidgets);
  });

  testWidgets('Tüm öğünler boş dönemde de açılır', (tester) async {
    await save(meal('old', daysAgo(400)));
    await pump(tester);

    expect(find.text('Bu dönemde kayıtlı öğün yok'), findsOneWidget);
    await tester.tap(find.text('Tüm öğünler'));
    await tester.pumpAndSettle();
    expect(find.text('route:${RouteNames.mealLog}'), findsOneWidget);
  });

  testWidgets('haftalık özet yalnız içinde bulunulan haftada', (tester) async {
    await save(meal('a', DateTime.now()));
    final container = await pump(tester);
    expect(find.byType(WeeklySummaryCard), findsOneWidget);

    container.read(calorieOffsetProvider.notifier).state = 1;
    await tester.pumpAndSettle();
    expect(find.byType(WeeklySummaryCard), findsNothing);

    container.read(calorieOffsetProvider.notifier).state = 0;
    container.read(caloriePeriodProvider.notifier).state = CaloriePeriod.month;
    await tester.pumpAndSettle();
    expect(find.byType(WeeklySummaryCard), findsNothing);
  });

  testWidgets('su kartı dönemin ortalamasını gösterir', (tester) async {
    final water = WaterLocalDataSourceImpl(db);
    for (final (day, glasses) in [(lastWeek(1), 4), (lastWeek(2), 7)]) {
      for (var i = 0; i < glasses; i++) {
        await water.addGlass(userId: 'user-1', now: day, goal: 8);
      }
    }
    final container = await pump(tester);
    expect(find.text('5,5 bardak'), findsNothing);

    container.read(calorieOffsetProvider.notifier).state = 1;
    await tester.pumpAndSettle();

    expect(find.text('5,5 bardak'), findsOneWidget);
  });

  testWidgets('su eklenince ortalama yenilenir', (tester) async {
    final container = await pump(tester);

    await WaterLocalDataSourceImpl(
      db,
    ).addGlass(userId: 'user-1', now: DateTime.now(), goal: 8);
    container.invalidate(waterTodayProvider);
    await tester.pumpAndSettle();

    expect(find.text('1 bardak'), findsOneWidget);
  });

  testWidgets('kilo kartı dönemdeki değişimi gösterir', (tester) async {
    await db
        .into(db.userMetrics)
        .insert(
          UserMetricsCompanion.insert(
            userId: 'user-1',
            sex: 'male',
            birthYear: 1990,
            heightCm: 180,
            weightKg: 78.4,
            targetWeightKg: const Value(75),
            activityLevel: 'light',
            updatedAt: DateTime.now(),
          ),
        );
    for (final (day, kg) in [(lastWeek(1), 79.0), (lastWeek(5), 78.4)]) {
      await db
          .into(db.weightEntries)
          .insert(
            WeightEntriesCompanion.insert(
              userId: 'user-1',
              day: waterDayKey(day),
              weightKg: kg,
            ),
          );
    }
    final container = await pump(tester);
    container.read(calorieOffsetProvider.notifier).state = 1;
    await tester.pumpAndSettle();

    expect(find.text('78,4 kg'), findsOneWidget);
    expect(find.text('Bu dönemde −0,6 kg'), findsOneWidget);

    await tester.tap(find.text('78,4 kg'));
    await tester.pumpAndSettle();
    expect(find.text('route:${RouteNames.weight}'), findsOneWidget);
  });

  testWidgets('dönemde tek tartı varken "kayıt yok" yazmaz', (tester) async {
    await db
        .into(db.userMetrics)
        .insert(
          UserMetricsCompanion.insert(
            userId: 'user-1',
            sex: 'male',
            birthYear: 1990,
            heightCm: 180,
            weightKg: 78.4,
            activityLevel: 'light',
            updatedAt: DateTime.now(),
          ),
        );
    await db
        .into(db.weightEntries)
        .insert(
          WeightEntriesCompanion.insert(
            userId: 'user-1',
            day: waterDayKey(DateTime.now()),
            weightKg: 78.4,
          ),
        );
    final container = await pump(tester);
    // Only the water card is without a record.
    expect(find.text('Bu dönemde kayıt yok'), findsOneWidget);

    container.read(calorieOffsetProvider.notifier).state = 1;
    await tester.pumpAndSettle();
    expect(find.text('Bu dönemde kayıt yok'), findsNWidgets(2));
  });

  testWidgets('hiç öğün yokken tarama düğmesi, su ve kilo kurulumu görünür', (
    tester,
  ) async {
    await pump(tester);

    expect(find.text('Yemek Tara'), findsOneWidget);
    expect(find.text('Su'), findsOneWidget);
    expect(find.text('Kilonu takip et'), findsOneWidget);
  });

  testWidgets('açılınca trends_opened bir kez yazılır', (tester) async {
    await pump(tester);

    expect(
      analytics.names.where((n) => n == FunnelEvents.trendsOpened),
      hasLength(1),
    );
  });

  testWidgets('dönem değişirken grafik spinner\'a çökmez', (tester) async {
    await save(meal('today', DateTime.now()));
    await pump(tester);
    expect(find.byType(CalorieStackedBarChart), findsOneWidget);

    // One frame, not pumpAndSettle: the jump only shows while loading.
    await tester.tap(find.text('Ay'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byType(CalorieStackedBarChart), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.byType(CalorieStackedBarChart), findsOneWidget);
  });

  group('hedef çizgisi', () {
    int? target(WidgetTester tester) => tester
        .widget<CalorieStackedBarChart>(find.byType(CalorieStackedBarChart))
        .targetKcal;

    testWidgets('ölçü yoksa geçirilmez', (tester) async {
      await save(meal('today', DateTime.now()));
      await pump(tester);
      expect(target(tester), isNull);
    });

    testWidgets('hafta ve ayda var, yılda yok (çubuk bir günü göstermez)', (
      tester,
    ) async {
      await save(meal('today', DateTime.now()));
      await pump(tester, personalTarget: 1800);
      expect(target(tester), 1800);

      await tester.tap(find.text('Ay'));
      await tester.pumpAndSettle();
      expect(target(tester), 1800);

      await tester.tap(find.text('Yıl'));
      await tester.pumpAndSettle();
      expect(target(tester), isNull);
    });
  });

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('$locale: küçük ekran ve büyük yazıda taşmaz', (tester) async {
      await save(meal('today', DateTime.now()));
      await pump(
        tester,
        locale: locale,
        size: const Size(320, 2600),
        textScale: 1.4,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('sağlık bağlı değilken tek Bağla kartı', (tester) async {
    await pump(tester);

    expect(find.byKey(const ValueKey('activity-connect-btn')), findsOneWidget);
    expect(find.byType(HealthChart), findsNothing);
  });

  testWidgets('aşağı çekince sağlık verisi yeniden okunur', (tester) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final health = FakeHealthDataService(
      daily: {
        HealthMetric.sleep: {today: 432},
      },
    );
    await pump(tester, health: health);
    expect(find.text('7 sa 12 dk'), findsOneWidget);

    health.daily = {
      HealthMetric.sleep: {today: 440},
    };
    await tester.fling(find.byType(ListView), const Offset(0, 600), 1000);
    await tester.pumpAndSettle();
    expect(find.text('7 sa 20 dk'), findsOneWidget);
  });
}
