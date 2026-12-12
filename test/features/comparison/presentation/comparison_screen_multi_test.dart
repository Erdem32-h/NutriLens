import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nutrilens/core/providers/locale_provider.dart';
import 'package:nutrilens/core/providers/monetization_provider.dart';
import 'package:nutrilens/core/theme/app_theme.dart';
import 'package:nutrilens/features/comparison/presentation/providers/comparison_provider.dart';
import 'package:nutrilens/features/comparison/presentation/screens/comparison_screen.dart';
import 'package:nutrilens/features/history/data/datasources/scan_history_local_datasource.dart';
import 'package:nutrilens/features/history/presentation/providers/history_provider.dart';
import 'package:nutrilens/features/product/domain/entities/nutriments_entity.dart';
import 'package:nutrilens/features/product/domain/entities/product_entity.dart';
import 'package:nutrilens/l10n/generated/app_localizations.dart';

ProductEntity _prod(String code, String name, double hp, double sugar) =>
    ProductEntity(
      barcode: code,
      productName: name,
      hpScore: hp,
      nutriments: NutrimentsEntity(sugars: sugar),
    );

void main() {
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'personal_priorities': ['lowSugar'],
    });
    prefs = await SharedPreferences.getInstance();
  });

  testWidgets('free user tapping + navigates to /paywall', (tester) async {
    final a = _prod('111', 'Urun A', 40, 25);
    final b = _prod('222', 'Urun B', 80, 3);

    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const ComparisonScreen(
            barcodeA: '111',
            barcodeB: '222',
          ),
        ),
        GoRoute(
          path: '/paywall',
          builder: (_, _) => const Scaffold(body: Text('PAYWALL')),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          isPremiumProvider.overrideWithValue(false),
          comparisonProvider((barcodeA: '111', barcodeB: '222')).overrideWith(
            (_) async => (a: a, b: b),
          ),
        ].cast(),
        child: MaterialApp.router(
          routerConfig: router,
          theme: AppTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('tr'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('compare_add_product_btn')));
    await tester.pumpAndSettle();

    expect(find.text('PAYWALL'), findsOneWidget);
  });

  testWidgets('premium user can add a 3rd product and remove it back to 2', (
    tester,
  ) async {
    final a = _prod('111', 'Urun A', 40, 25);
    final b = _prod('222', 'Urun B', 80, 3);
    final c = _prod('333', 'Urun C', 90, 1);

    final historyItemC = ScanHistoryWithProduct(
      id: '1',
      barcode: '333',
      scannedAt: DateTime(2026, 12, 12),
      productName: 'Urun C',
      currentHpScore: 90,
    );

    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const ComparisonScreen(
            barcodeA: '111',
            barcodeB: '222',
          ),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          isPremiumProvider.overrideWithValue(true),
          comparisonProvider((barcodeA: '111', barcodeB: '222')).overrideWith(
            (_) async => (a: a, b: b),
          ),
          multiComparisonProvider('111,222,333').overrideWith(
            (_) async => [a, b, c],
          ),
          favoritesProvider.overrideWith((_) async => const []),
          scanHistoryProvider.overrideWith((_) async => [historyItemC]),
        ].cast(),
        child: MaterialApp.router(
          routerConfig: router,
          theme: AppTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('tr'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('compare_add_product_btn')));
    await tester.pumpAndSettle();

    // Tap Urun C in picker sheet
    await tester.tap(find.text('Urun C'));
    await tester.pumpAndSettle();

    // All 3 products visible
    expect(find.text('Urun A'), findsOneWidget);
    expect(find.text('Urun B'), findsOneWidget);
    expect(find.text('Urun C'), findsOneWidget);
    expect(find.text('Senin için'), findsOneWidget);

    // Remove 3rd product
    await tester.tap(find.byKey(const Key('compare_remove_2')));
    await tester.pumpAndSettle();

    expect(find.text('Urun C'), findsNothing);
  });
}
