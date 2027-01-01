import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nutrilens/config/router/route_names.dart';
import 'package:nutrilens/features/meals/presentation/widgets/quick_add_meal_card.dart';
import 'package:nutrilens/features/scanner/presentation/providers/scanner_mode_provider.dart';
import 'package:nutrilens/config/drift/app_database.dart';
import 'package:nutrilens/core/providers/locale_provider.dart';
import 'package:nutrilens/core/providers/monetization_provider.dart';
import 'package:nutrilens/core/session/app_session.dart';
import 'package:nutrilens/core/theme/app_theme.dart';
import 'package:nutrilens/core/widgets/cozy_tile.dart';
import 'package:nutrilens/features/activity/domain/health_data.dart';
import 'package:nutrilens/features/activity/presentation/providers/activity_provider.dart';
import 'package:nutrilens/features/auth/presentation/providers/auth_provider.dart';
import 'package:nutrilens/features/fasting/domain/fasting_session.dart';
import 'package:nutrilens/features/feed/domain/feed_item.dart';
import 'package:nutrilens/features/feed/presentation/providers/feed_provider.dart';
import 'package:nutrilens/features/feed/presentation/screens/feed_screen.dart';
import 'package:nutrilens/features/feed/presentation/widgets/today_card.dart';
import 'package:nutrilens/features/feed/presentation/widgets/feed_day_card.dart';
import 'package:nutrilens/features/feed/presentation/widgets/feed_tile.dart';
import 'package:nutrilens/features/meals/data/datasources/meal_local_datasource.dart';
import 'package:nutrilens/features/meals/domain/entities/meal_entry_entity.dart';
import 'package:nutrilens/features/product/domain/entities/nutriments_entity.dart';
import 'package:nutrilens/features/product/presentation/providers/product_provider.dart';
import 'package:nutrilens/features/water/data/datasources/water_local_datasource.dart';
import 'package:nutrilens/features/water/presentation/widgets/water_card.dart';
import 'package:nutrilens/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

late SharedPreferences _prefs;

Widget wrap(
  AppDatabase db, {
  Locale locale = const Locale('tr'),
  GoRouter? router,
  Future<RecentHealth?>? health,
}) => ProviderScope(
  overrides: [
    appDatabaseProvider.overrideWithValue(db),
    effectiveUserIdProvider.overrideWithValue('user-1'),
    // MealsScreen, mealCloudSyncProvider'ı da watch ediyor; o da
    // currentUserProvider + isPremiumProvider'ı koşulsuz watch eder
    // (meal_provider.dart — `if` kontrolünden ÖNCE ikisi de okunur).
    // Bu ikisi olmadan zincir Supabase/RevenueCat'e uzanır ve testte
    // patlar — bu yüzden burada da kısa devre ediyoruz.
    currentUserProvider.overrideWithValue(null),
    isPremiumProvider.overrideWithValue(false),
    sharedPreferencesProvider.overrideWithValue(_prefs),
    if (health != null) recentHealthProvider.overrideWith((_) => health),
  ].cast(),
  child: MaterialApp.router(
    // context.colors, AppColorsExtension olmayan bir temada debug
    // assert fırlatır (app_colors.dart:311-320) — Task 9'da aynı
    // sebeple eklenmişti, burada da gerekli.
    theme: AppTheme.light,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    locale: locale,
    routerConfig:
        router ??
        GoRouter(
          routes: [GoRoute(path: '/', builder: (_, _) => const FeedScreen())],
        ),
  ),
);

MealEntryEntity meal(String id, DateTime at, {double? hpScore}) =>
    MealEntryEntity(
      id: id,
      userId: 'user-1',
      mealName: 'Mercimek çorbası',
      brand: 'Ev yapımı',
      mealType: MealType.lunch,
      capturedAt: at,
      ingredientsText: 'Mercimek',
      nutriments: const NutrimentsEntity(energyKcal: 400),
      calories: 400,
      hpScore: hpScore,
      aiRawJson: '{}',
    );

Future<void> pumpFeed(
  WidgetTester tester,
  AppDatabase db, {
  Size size = const Size(800, 1800),
  Locale locale = const Locale('tr'),
  Future<RecentHealth?>? health,
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(wrap(db, locale: locale, health: health));
  await tester.pumpAndSettle();
}

void main() {
  late AppDatabase db;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    _prefs = await SharedPreferences.getInstance();
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });
  tearDown(() => db.close());

  testWidgets('su kartı en üstte', (tester) async {
    await pumpFeed(tester, db);

    expect(
      tester.getTopLeft(find.byType(WaterCard)).dy,
      lessThan(tester.getTopLeft(find.byType(TodayCard)).dy),
    );
  });

  testWidgets('dünkü öğün Dün başlığı altında', (tester) async {
    final now = DateTime.now();
    final meals = MealLocalDataSourceImpl(db);
    await meals.saveMeal(meal('a', now));
    await meals.saveMeal(
      meal('b', DateTime(now.year, now.month, now.day - 1, 12)),
    );

    await pumpFeed(tester, db);

    expect(find.byType(FeedTile), findsNWidgets(2));
    expect(find.text('Bugün'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Bugün')).dy,
      lessThan(tester.getTopLeft(find.text('Dün')).dy),
    );
  });

  testWidgets('su kaydı akışta tek satır', (tester) async {
    await WaterLocalDataSourceImpl(
      db,
    ).addGlass(userId: 'user-1', now: DateTime.now(), goal: 8);

    await pumpFeed(tester, db);

    expect(find.byType(FeedTile), findsOneWidget);
  });

  testWidgets('30 günde 100 öğünden fazlası da akışta', (tester) async {
    final now = DateTime.now();
    final meals = MealLocalDataSourceImpl(db);
    for (var i = 0; i < 100; i++) {
      await meals.saveMeal(meal('n$i', now));
    }
    await meals.saveMeal(
      meal('old', DateTime(now.year, now.month, now.day - 20, 12)),
    );

    await pumpFeed(tester, db);

    final feed = await ProviderScope.containerOf(
      tester.element(find.byType(FeedScreen)),
    ).read(feedProvider.future);
    expect(feed, hasLength(2));
  });

  testWidgets('aşağı çekince su kartı yeniden okur', (tester) async {
    await pumpFeed(tester, db);
    // Written behind the providers' back, like midnight passing.
    await WaterLocalDataSourceImpl(
      db,
    ).addGlass(userId: 'user-1', now: DateTime.now(), goal: 8);

    await tester.fling(
      find.byType(CustomScrollView),
      const Offset(0, 600),
      1000,
    );
    await tester.pumpAndSettle();

    // The card itself, not the feed row below it.
    expect(
      find.descendant(
        of: find.byType(WaterCard),
        matching: find.textContaining('1 / '),
      ),
      findsOneWidget,
    );
  });

  // The fasting card counts live; a frozen copy under it would disagree.
  testWidgets('aktif oruç satırında donmuş süre yok', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        locale: const Locale('tr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: FeedTile(
            item: FastingFeedItem(
              FastingSession(
                id: 'a',
                userId: 'user-1',
                startedAt: DateTime.now().subtract(const Duration(hours: 2)),
                targetMinutes: 960,
              ),
              DateTime.now(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Geçen'), findsNothing);
  });

  testWidgets('gizli kartlar boşluk bırakmaz', (tester) async {
    final now = DateTime.now();
    await MealLocalDataSourceImpl(
      db,
    ).saveMeal(meal('a', DateTime(now.year, now.month, now.day - 1, 12)));

    await pumpFeed(tester, db);

    expect(
      tester.getTopLeft(find.byType(FeedDayCard).first).dy -
          tester.getBottomLeft(find.byType(QuickAddMealCard)).dy,
      lessThan(30),
    );
  });

  testWidgets('alttaki günlük kartı yok', (tester) async {
    await pumpFeed(tester, db);

    expect(find.byType(CozyTile), findsNothing);
  });

  testWidgets('Arapçada kalori birimi Arapça', (tester) async {
    await pumpFeed(tester, db, locale: const Locale('ar'));

    expect(find.text('0 / 2000 سعرة'), findsOneWidget);
  });

  testWidgets('kaydırınca durum çubuğunun arkası kapanır', (tester) async {
    tester.view.padding = const FakeViewPadding(top: 120);
    addTearDown(tester.view.resetPadding);
    await pumpFeed(tester, db, size: const Size(800, 500));
    double opacity() => tester
        .widget<Opacity>(find.byKey(const ValueKey('status-bar-scrim')))
        .opacity;

    expect(opacity(), 0);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(opacity(), 1);
  });

  testWidgets('son satır Tara düğmesinin altında kalmaz', (tester) async {
    final meals = MealLocalDataSourceImpl(db);
    for (var i = 0; i < 8; i++) {
      await meals.saveMeal(
        meal('$i', DateTime.now().subtract(Duration(days: i))),
      );
    }
    await pumpFeed(tester, db, size: const Size(400, 800));

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -5000));
    await tester.pumpAndSettle();

    expect(
      tester.getBottomLeft(find.byType(FeedDayCard).last).dy,
      lessThanOrEqualTo(
        tester.getTopLeft(find.byKey(const Key('scan-button-feed'))).dy,
      ),
    );
  });

  for (final key in [
    'feed-scan-food',
    'quick-add-camera',
    'scan-button-feed',
  ]) {
    testWidgets('$key taramayı AI modunda açar', (tester) async {
      final router = GoRouter(
        routes: [
          GoRoute(path: '/', builder: (_, _) => const FeedScreen()),
          GoRoute(
            path: '/scanner',
            name: RouteNames.scanner,
            builder: (_, _) => const Text('tarayici'),
          ),
        ],
      );
      await tester.binding.setSurfaceSize(const Size(800, 1800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(wrap(db, router: router));
      await tester.pumpAndSettle();
      final container = ProviderScope.containerOf(
        tester.element(find.byType(FeedScreen)),
      );

      await tester.tap(find.byKey(Key(key)));
      await tester.pumpAndSettle();

      expect(find.text('tarayici'), findsOneWidget);
      expect(container.read(pendingScannerModeProvider), 1);
    });
  }

  testWidgets('veri yokken boş durum', (tester) async {
    await pumpFeed(tester, db);

    expect(find.textContaining('Bugün henüz bir şey yok'), findsOneWidget);
  });

  testWidgets('sağlık bağlı değilken bağla düğmesi', (tester) async {
    await pumpFeed(tester, db);

    expect(find.byKey(const ValueKey('activity-connect-btn')), findsOneWidget);
    // Health access has to be named where it is asked for (App Store 2.5.1).
    expect(find.textContaining('salt okuma'), findsOneWidget);
  });

  testWidgets('Arapça 320 pt taşmaz', (tester) async {
    await MealLocalDataSourceImpl(db).saveMeal(meal('a', DateTime.now()));

    await pumpFeed(
      tester,
      db,
      size: const Size(320, 1800),
      locale: const Locale('ar'),
    );

    expect(tester.takeException(), isNull);
  });

  group('gün kartları', () {
    DateTime yesterdayNoon() {
      final now = DateTime.now();
      return DateTime(now.year, now.month, now.day - 1, 12);
    }

    Finder card(String title) =>
        find.ancestor(of: find.text(title), matching: find.byType(FeedDayCard));

    Future<void> pumpRouted(WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      GoRoute stub(String path, String name) => GoRoute(
        path: path,
        name: name,
        builder: (_, _) => Text('route:$name'),
      );
      await tester.pumpWidget(
        wrap(
          db,
          router: GoRouter(
            routes: [
              GoRoute(path: '/', builder: (_, _) => const FeedScreen()),
              stub('/meal', RouteNames.mealDetail),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('gün başına tek kart', (tester) async {
      final now = DateTime.now();
      final meals = MealLocalDataSourceImpl(db);
      await meals.saveMeal(meal('a', now));
      await meals.saveMeal(meal('b', now));
      await meals.saveMeal(meal('c', yesterdayNoon()));

      await pumpFeed(tester, db);

      expect(find.byType(FeedDayCard), findsNWidgets(2));
      expect(find.byType(FeedTile), findsNWidgets(3));
    });

    testWidgets('dün başlığında kalori var', (tester) async {
      final meals = MealLocalDataSourceImpl(db);
      await meals.saveMeal(meal('a', yesterdayNoon()));
      await meals.saveMeal(meal('b', yesterdayNoon()));

      await pumpFeed(tester, db);

      expect(
        find.descendant(of: card('Dün'), matching: find.text('800 kcal')),
        findsOneWidget,
      );
    });

    testWidgets('yalnız su olan günde kalori yazmaz', (tester) async {
      await WaterLocalDataSourceImpl(
        db,
      ).addGlass(userId: 'user-1', now: yesterdayNoon(), goal: 8);

      await pumpFeed(tester, db);

      expect(
        find.descendant(of: card('Dün'), matching: find.textContaining('kcal')),
        findsNothing,
      );
    });

    testWidgets('yalnız bugün boşsa metin var, düğme yok', (tester) async {
      await MealLocalDataSourceImpl(db).saveMeal(meal('a', yesterdayNoon()));

      await pumpFeed(tester, db);

      expect(card('Bugün'), findsOneWidget);
      expect(find.textContaining('Bugün henüz bir şey yok'), findsOneWidget);
      expect(find.byKey(const ValueKey('feed-scan-food')), findsNothing);
    });

    // The My meals tab next door has the list.
    testWidgets('Tüm öğünler düğmesi yok', (tester) async {
      await MealLocalDataSourceImpl(db).saveMeal(meal('a', DateTime.now()));

      await pumpFeed(tester, db);

      expect(card('Bugün'), findsOneWidget);
      expect(find.text('Tüm öğünler'), findsNothing);
    });

    testWidgets('öğün satırı ayrıntıyı açar', (tester) async {
      await MealLocalDataSourceImpl(
        db,
      ).saveMeal(meal('a', yesterdayNoon(), hpScore: 80));
      await pumpRouted(tester);
      expect(find.textContaining('Skor'), findsOneWidget);

      await tester.tap(find.byType(FeedTile));
      await tester.pumpAndSettle();

      expect(find.text('route:${RouteNames.mealDetail}'), findsOneWidget);
    });

    testWidgets('öğün satırına uzun basınca silme sorulur', (tester) async {
      await MealLocalDataSourceImpl(db).saveMeal(meal('a', yesterdayNoon()));
      await pumpRouted(tester);

      await tester.longPress(find.byType(FeedTile));
      await tester.pumpAndSettle();

      expect(find.text('Öğünü sil'), findsOneWidget);
    });
  });

  testWidgets('sağlık okuması bitmese de öğünler görünür', (tester) async {
    await MealLocalDataSourceImpl(db).saveMeal(meal('a', DateTime.now()));

    await pumpFeed(tester, db, health: Completer<RecentHealth?>().future);

    expect(find.byType(FeedTile), findsOneWidget);
  });

  testWidgets('antrenman satırı yalnız kaydedileni yazar', (tester) async {
    final now = DateTime.now();
    final midnight = DateTime(now.year, now.month, now.day);
    Workout workout(
      WorkoutKind kind,
      int minutes, {
      double? meters,
      int? kcal,
    }) => Workout(
      kind: kind,
      start: midnight.subtract(Duration(minutes: minutes)),
      end: midnight,
      distanceMeters: meters,
      kcal: kcal,
    );

    await pumpFeed(
      tester,
      db,
      health: Future.value(
        RecentHealth(
          workouts: [
            workout(WorkoutKind.running, 32, meters: 5240, kcal: 290),
            workout(WorkoutKind.strength, 45, kcal: 210),
            workout(WorkoutKind.yoga, 75),
          ],
        ),
      ),
    );

    expect(find.text('Koşu'), findsOneWidget);
    expect(find.text('32 dk · 5,2 km · 290 kcal'), findsOneWidget);
    expect(find.text('45 dk · 210 kcal'), findsOneWidget);
    expect(find.text('1 sa 15 dk'), findsOneWidget);

    // Nothing to open behind it.
    await tester.tap(find.text('Koşu'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
