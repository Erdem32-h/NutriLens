import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/config/drift/app_database.dart';
import 'package:nutrilens/core/analytics/analytics_event.dart';
import 'package:nutrilens/core/analytics/analytics_provider.dart';
import 'package:nutrilens/core/providers/locale_provider.dart';
import 'package:nutrilens/core/providers/monetization_provider.dart';
import 'package:nutrilens/core/session/app_session.dart';
import 'package:nutrilens/core/theme/app_theme.dart';
import 'package:nutrilens/features/auth/presentation/providers/auth_provider.dart';
import 'package:nutrilens/features/meals/data/datasources/meal_local_datasource.dart';
import 'package:nutrilens/features/meals/domain/entities/meal_entry_entity.dart';
import 'package:nutrilens/features/meals/presentation/meal_display.dart';
import 'package:nutrilens/features/meals/presentation/providers/meal_logger.dart';
import 'package:nutrilens/features/meals/presentation/screens/all_meals_screen.dart';
import 'package:nutrilens/features/meals/presentation/widgets/meal_tile.dart';
import 'package:nutrilens/features/product/domain/entities/nutriments_entity.dart';
import 'package:nutrilens/features/product/presentation/providers/product_provider.dart';
import 'package:nutrilens/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../water/water_widget_harness.dart' show RecordingAnalytics;

MealEntryEntity meal(String id, DateTime at) => MealEntryEntity(
  id: id,
  userId: 'user-1',
  mealName: 'Öğün $id',
  brand: 'Ev yapımı',
  mealType: MealType.breakfast,
  capturedAt: at,
  ingredientsText: 'Yumurta',
  nutriments: const NutrimentsEntity(energyKcal: 400, proteins: 20),
  calories: 400,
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

  Future<void> pump(
    WidgetTester tester, {
    Locale locale = const Locale('tr'),
    Size size = const Size(400, 800),
  }) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          effectiveUserIdProvider.overrideWithValue('user-1'),
          currentUserProvider.overrideWithValue(null),
          isPremiumProvider.overrideWithValue(false),
          sharedPreferencesProvider.overrideWithValue(prefs),
          analyticsServiceProvider.overrideWithValue(analytics),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: locale,
          home: const AllMealsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// [count] meals, two a day going back from now; `0` is the newest.
  Future<void> seed(int count) async {
    final store = MealLocalDataSourceImpl(db);
    final now = DateTime.now();
    for (var i = 0; i < count; i++) {
      await store.saveMeal(meal('$i', now.subtract(Duration(hours: 12 * i))));
    }
  }

  final list = find.byType(Scrollable).first;

  testWidgets('öğünler gün başlıkları altında', (tester) async {
    final now = DateTime.now();
    final store = MealLocalDataSourceImpl(db);
    await store.saveMeal(meal('a', now));
    await store.saveMeal(
      meal('b', DateTime(now.year, now.month, now.day - 1, 12)),
    );

    await pump(tester);

    expect(find.byType(MealTile), findsNWidgets(2));
    expect(
      tester.getTopLeft(find.text('Bugün')).dy,
      lessThan(tester.getTopLeft(find.text('Dün')).dy),
    );
  });

  testWidgets('250 öğünün en eskisine kaydırılır', (tester) async {
    await seed(250);
    await pump(tester);

    await tester.scrollUntilVisible(
      find.text('Öğün 249'),
      900,
      scrollable: list,
      maxScrolls: 200,
    );

    expect(find.text('Öğün 249'), findsOneWidget);
  });

  testWidgets('sayfa büyüdükten sonra silince liste başa dönmez', (
    tester,
  ) async {
    await seed(150);
    await pump(tester);
    await tester.scrollUntilVisible(
      find.text('Öğün 130'),
      900,
      scrollable: list,
      maxScrolls: 200,
    );
    double offset() => tester.state<ScrollableState>(list).position.pixels;
    final before = offset();
    final shown = tester.widget<MealTile>(find.byType(MealTile).first).meal;

    await ProviderScope.containerOf(
      tester.element(find.byType(AllMealsScreen)),
    ).read(mealLoggerProvider).delete(shown);
    await tester.pumpAndSettle();

    expect(find.text(shown.mealName), findsNothing);
    expect(offset(), closeTo(before, 300));
  });

  testWidgets('boş durumda Yemek Tara düğmesi var', (tester) async {
    await pump(tester);

    expect(find.text('Yemek Tara'), findsOneWidget);
  });

  testWidgets('son öğün Tara düğmesinin altında kalmaz', (tester) async {
    // iPhone home indicator / Android three-button bar.
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(bottom: 48);
    tester.view.viewPadding = const FakeViewPadding(bottom: 48);
    addTearDown(tester.view.reset);
    await seed(12);
    await pump(tester);

    // Lazy slivers only estimate their extent: jump until it stops growing.
    final position = tester.state<ScrollableState>(list).position;
    do {
      position.jumpTo(position.maxScrollExtent);
      await tester.pumpAndSettle();
    } while (position.extentAfter > 0);

    expect(
      tester.getBottomLeft(find.byType(MealTile).last).dy,
      lessThanOrEqualTo(
        tester.getTopLeft(find.byKey(const Key('scan-button-meals'))).dy,
      ),
    );
  });

  testWidgets('açılınca meal_log_opened bir kez yazılır', (tester) async {
    await pump(tester);

    expect(
      analytics.names.where((n) => n == FunnelEvents.mealLogOpened),
      hasLength(1),
    );
  });

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('$locale: küçük ekranda taşmaz', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.4;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await seed(3);
      await pump(tester, locale: locale, size: const Size(320, 640));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('dayLabel: bugün, dün, gün adı ve başka yıl', (tester) async {
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('tr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (c) {
            context = c;
            return const SizedBox();
          },
        ),
      ),
    );
    final now = DateTime(2026, 12, 28, 9);
    String label(DateTime day) => dayLabel(context, day, now: now);

    expect(label(DateTime(2026, 12, 28)), 'Bugün');
    expect(label(DateTime(2026, 12, 27)), 'Dün');
    expect(label(DateTime(2026, 12, 21)), '21 Aralık Pazartesi');
    expect(label(DateTime(2025, 12, 23)), contains('2025'));
  });
}
