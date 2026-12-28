import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nutrilens/config/drift/app_database.dart';
import 'package:nutrilens/config/router/route_names.dart';
import 'package:nutrilens/core/providers/locale_provider.dart';
import 'package:nutrilens/core/session/app_session.dart';
import 'package:nutrilens/core/theme/app_theme.dart';
import 'package:nutrilens/features/activity/presentation/widgets/activity_row.dart';
import 'package:nutrilens/features/feed/presentation/widgets/today_card.dart';
import 'package:nutrilens/features/meals/presentation/providers/meal_provider.dart';
import 'package:nutrilens/features/product/presentation/providers/product_provider.dart';
import 'package:nutrilens/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<void> pump(
    WidgetTester tester, {
    bool failTotal = false,
    bool settle = true,
    Locale locale = const Locale('tr'),
  }) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          effectiveUserIdProvider.overrideWithValue('user-1'),
          sharedPreferencesProvider.overrideWithValue(prefs),
          if (failTotal)
            todayCalorieTotalProvider.overrideWith(
              (ref) async => throw Exception('db'),
            ),
        ],
        child: MaterialApp.router(
          theme: AppTheme.light,
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: GoRouter(
            routes: [
              GoRoute(
                path: '/',
                builder: (_, _) => const Scaffold(
                  body: SingleChildScrollView(child: TodayCard()),
                ),
              ),
              GoRoute(
                path: '/trends',
                name: RouteNames.trends,
                builder: (_, _) => const Text('trendler'),
              ),
            ],
          ),
        ),
      ),
    );
    // A failing read keeps retrying, so it never settles.
    settle ? await tester.pumpAndSettle() : await tester.pump();
  }

  testWidgets('hedef, sağlık uyarısı ve hareket tek kartta', (tester) async {
    await pump(tester);

    expect(find.text('0 / 2000 kcal'), findsOneWidget);
    expect(
      find.text('Tahmini değerdir, tıbbi tavsiye yerine geçmez.'),
      findsOneWidget,
    );
    expect(find.byType(ActivityRow), findsOneWidget);
  });

  testWidgets('halkaya dokununca Trendler açılır', (tester) async {
    await pump(tester);

    await tester.tap(find.byKey(const ValueKey('today-ring')));
    await tester.pumpAndSettle();

    expect(find.text('trendler'), findsOneWidget);
  });

  testWidgets('kalori okunamazsa yeniden denerken de hata yazar', (
    tester,
  ) async {
    await pump(tester, failTotal: true, settle: false);

    expect(find.text('Öğünler yüklenemedi.'), findsOneWidget);
    expect(find.byType(ActivityRow), findsOneWidget);
  });

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('$locale: küçük ekran ve büyük yazıda taşmaz', (tester) async {
      await tester.binding.setSurfaceSize(const Size(280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      tester.platformDispatcher.textScaleFactorTestValue = 1.4;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pump(tester, locale: locale);
      expect(tester.takeException(), isNull);
    });
  }
}
