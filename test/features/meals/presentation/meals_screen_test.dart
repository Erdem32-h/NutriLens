import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nutrilens/config/drift/app_database.dart';
import 'package:nutrilens/config/router/route_names.dart';
import 'package:nutrilens/core/providers/locale_provider.dart';
import 'package:nutrilens/core/providers/monetization_provider.dart';
import 'package:nutrilens/core/session/app_session.dart';
import 'package:nutrilens/core/theme/app_theme.dart';
import 'package:nutrilens/features/auth/presentation/providers/auth_provider.dart';
import 'package:nutrilens/features/feed/presentation/widgets/today_card.dart';
import 'package:nutrilens/features/meals/data/datasources/meal_local_datasource.dart';
import 'package:nutrilens/features/meals/domain/entities/meal_entry_entity.dart';
import 'package:nutrilens/features/meals/presentation/screens/meals_screen.dart';
import 'package:nutrilens/features/meals/presentation/widgets/calorie_insights.dart';
import 'package:nutrilens/features/meals/presentation/widgets/meal_tile.dart';
import 'package:nutrilens/features/product/domain/entities/nutriments_entity.dart';
import 'package:nutrilens/features/product/presentation/providers/product_provider.dart';
import 'package:nutrilens/features/scanner/presentation/providers/scanner_mode_provider.dart';
import 'package:nutrilens/features/water/presentation/widgets/water_card.dart';
import 'package:nutrilens/features/weight/presentation/widgets/weight_card.dart';
import 'package:nutrilens/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase.forTesting(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<void> seed(int count) async {
    final now = DateTime.now();
    for (var i = 0; i < count; i++) {
      await MealLocalDataSourceImpl(db).saveMeal(
        MealEntryEntity(
          id: '$i',
          userId: 'user-1',
          mealName: 'Öğün $i',
          brand: 'Ev yapımı',
          mealType: MealType.lunch,
          capturedAt: now.subtract(Duration(minutes: i)),
          ingredientsText: 'Mercimek',
          nutriments: const NutrimentsEntity(energyKcal: 400),
          calories: 400,
          aiRawJson: '{}',
        ),
      );
    }
  }

  Future<void> pump(
    WidgetTester tester, {
    Locale locale = const Locale('tr'),
    Size size = const Size(400, 3000),
  }) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const MealsScreen()),
        GoRoute(
          path: '/scanner',
          name: RouteNames.scanner,
          builder: (_, _) => const Text('tarayici'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          effectiveUserIdProvider.overrideWithValue('user-1'),
          currentUserProvider.overrideWithValue(null),
          isPremiumProvider.overrideWithValue(false),
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: MaterialApp.router(
          theme: AppTheme.light,
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('eski sekmenin kartları ve öğün listesi bir arada', (
    tester,
  ) async {
    await seed(2);
    await pump(tester);

    expect(find.text('Öğünlerim'), findsOneWidget);
    for (final card in [WaterCard, TodayCard, WeightCard, CalorieInsights]) {
      expect(find.byType(card), findsOneWidget, reason: '$card');
    }
    expect(find.text('Diyetisyen raporu'), findsOneWidget);
    expect(find.byType(MealTile), findsNWidgets(2));
  });

  testWidgets('öğün yokken tek Yemek Tara düğmesi, rapor yok', (tester) async {
    await pump(tester);

    expect(find.text('Henüz öğün yok'), findsOneWidget);
    expect(find.text('Yemek Tara'), findsOneWidget);
    expect(find.text('Diyetisyen raporu'), findsNothing);
  });

  testWidgets('Tara düğmesi yemek modunda açar', (tester) async {
    await pump(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(MealsScreen)),
    );

    await tester.tap(find.byKey(const Key('scan-button-my-meals')));
    await tester.pumpAndSettle();

    expect(find.text('tarayici'), findsOneWidget);
    expect(container.read(pendingScannerModeProvider), 1);
  });

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('$locale: küçük ekranda baştan sona taşmaz', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.4;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await seed(3);
      await pump(tester, locale: locale, size: const Size(320, 640));
      for (var i = 0; i < 12; i++) {
        await tester.drag(find.byType(CustomScrollView), const Offset(0, -400));
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
    });
  }
}
