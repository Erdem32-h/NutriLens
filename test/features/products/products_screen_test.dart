import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nutrilens/config/router/route_names.dart';
import 'package:nutrilens/features/scanner/presentation/providers/scanner_mode_provider.dart';
import 'package:nutrilens/config/router/app_router.dart';
import 'package:nutrilens/core/theme/app_theme.dart';
import 'package:nutrilens/features/counterfeit/presentation/providers/counterfeit_provider.dart';
import 'package:nutrilens/features/favorites/presentation/widgets/favorites_tab.dart';
import 'package:nutrilens/features/history/presentation/providers/history_provider.dart';
import 'package:nutrilens/features/history/presentation/widgets/history_tab.dart';
import 'package:nutrilens/features/products/presentation/screens/products_screen.dart';
import 'package:nutrilens/l10n/generated/app_localizations.dart';

Future<void> pumpProducts(
  WidgetTester tester, {
  ProductsSection initial = ProductsSection.history,
  Locale locale = const Locale('tr'),
  Size size = const Size(400, 800),
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        scanHistoryProvider.overrideWith((ref) async => []),
        favoritesProvider.overrideWith((ref) async => []),
        blacklistProvider.overrideWith((ref) async => []),
        pastScanCounterfeitAlertsProvider.overrideWith((ref) async => []),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ProductsScreen(initial: initial),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder tab(String text) => find.widgetWithText(Tab, text);

void main() {
  testWidgets('Tara düğmesi barkod modunda açar', (tester) async {
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const ProductsScreen()),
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
          scanHistoryProvider.overrideWith((ref) async => []),
          favoritesProvider.overrideWith((ref) async => []),
          blacklistProvider.overrideWith((ref) async => []),
          pastScanCounterfeitAlertsProvider.overrideWith((ref) async => []),
        ],
        child: MaterialApp.router(
          theme: AppTheme.light,
          locale: const Locale('tr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(ProductsScreen)),
    );

    await tester.tap(find.byKey(const Key('scan-button-products')));
    await tester.pumpAndSettle();

    expect(find.text('tarayici'), findsOneWidget);
    expect(container.read(pendingScannerModeProvider), 0);
  });

  testWidgets('karşılaştırma seçimi açıkken Tara gizlenir', (tester) async {
    await pumpProducts(tester, initial: ProductsSection.favorites);
    expect(find.byKey(const Key('scan-button-products')), findsOneWidget);

    await tester.tap(find.byTooltip('Kıyasla'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('scan-button-products')), findsNothing);
  });

  testWidgets('Geçmiş ilk açılır', (tester) async {
    await pumpProducts(tester);

    expect(find.byType(HistoryTab), findsOneWidget);
    expect(tab('Geçmiş'), findsOneWidget);
    expect(tab('Favoriler'), findsOneWidget);
    expect(tab('Kara Liste'), findsOneWidget);
  });

  testWidgets('favorilerle açılabilir, alışveriş listesi orada', (
    tester,
  ) async {
    await pumpProducts(tester, initial: ProductsSection.favorites);

    expect(find.byType(FavoritesTab), findsOneWidget);
    expect(
      find.byKey(const Key('favorites_shopping_list_entry')),
      findsOneWidget,
    );
  });

  testWidgets('karşılaştırma yalnız Favoriler bölümünde', (tester) async {
    await pumpProducts(tester);
    expect(find.byTooltip('Kıyasla'), findsNothing);

    await tester.tap(tab('Favoriler'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Kıyasla'), findsOneWidget);
  });

  testWidgets('bölüm değişince karşılaştırma seçimi kapanır', (tester) async {
    await pumpProducts(tester, initial: ProductsSection.favorites);
    await tester.tap(find.byTooltip('Kıyasla'));
    await tester.pumpAndSettle();
    expect(find.textContaining('(0/2)'), findsOneWidget);

    await tester.tap(tab('Kara Liste'));
    await tester.pumpAndSettle();
    expect(find.textContaining('(0/2)'), findsNothing);

    await tester.tap(tab('Favoriler'));
    await tester.pumpAndSettle();
    expect(find.textContaining('(0/2)'), findsNothing);
  });

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('$locale: küçük ekranda taşmaz', (tester) async {
      await pumpProducts(
        tester,
        initial: ProductsSection.favorites,
        locale: locale,
        size: const Size(320, 640),
      );
      expect(tester.takeException(), isNull);
    });
  }

  test('eski adresler Ürünler bölümlerine gider', () {
    expect(legacyProductsRedirect('/history'), '/products');
    expect(legacyProductsRedirect('/favorites'), '/products?tab=favorites');
    expect(legacyProductsRedirect('/meals'), isNull);
  });
}
