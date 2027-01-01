import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nutrilens/core/providers/monetization_provider.dart';
import 'package:nutrilens/features/scanner/presentation/screens/scanner_page.dart';

void main() {
  Future<GoRouter> pump(WidgetTester tester, String initialLocation) async {
    final router = GoRouter(
      initialLocation: initialLocation,
      routes: [
        GoRoute(path: '/meals', builder: (_, _) => const Text('akis')),
        GoRoute(path: '/products', builder: (_, _) => const Text('urunler')),
        GoRoute(
          path: '/scanner',
          builder: (_, _) =>
              const ScannerPage(child: SizedBox.expand(key: Key('kamera'))),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [isPremiumProvider.overrideWithValue(true)],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    return router;
  }

  testWidgets('go ile açılınca geri Akışım\'a döner', (tester) async {
    await pump(tester, '/scanner');

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('akis'), findsOneWidget);
  });

  testWidgets('push ile açılınca geri gelinen sayfaya döner', (tester) async {
    final router = await pump(tester, '/products');
    router.push('/scanner');
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('urunler'), findsOneWidget);
  });

  testWidgets('widget, açık taramanın üstüne ikinci tarama koymaz', (
    tester,
  ) async {
    final router = await pump(tester, '/products');
    router.push('/scanner');
    await tester.pumpAndSettle();
    final first = tester.element(find.byType(ScannerPage));

    openScannerFromOutside(router);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(ScannerPage, skipOffstage: false), findsOneWidget);
    expect(tester.element(find.byType(ScannerPage)), same(first));
  });

  testWidgets('widget, taramanın üstündeki sayfayı kapatıp ona döner', (
    tester,
  ) async {
    final router = await pump(tester, '/products');
    router.push('/scanner');
    await tester.pumpAndSettle();
    final first = tester.element(find.byType(ScannerPage));
    router.push('/meals');
    await tester.pumpAndSettle();

    openScannerFromOutside(router);
    await tester.pumpAndSettle();

    expect(tester.element(find.byType(ScannerPage)), same(first));
  });

  testWidgets('tarama açık değilken widget taramayı açar', (tester) async {
    final router = await pump(tester, '/products');

    openScannerFromOutside(router);
    await tester.pumpAndSettle();

    expect(find.byType(ScannerPage), findsOneWidget);
  });

  testWidgets('alt güvenli alan korunur', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(bottom: 34);
    addTearDown(tester.view.reset);
    await pump(tester, '/scanner');

    final screen = tester.view.physicalSize.height;
    expect(
      tester.getBottomLeft(find.byKey(const Key('kamera'))).dy,
      screen - 34,
    );
  });
}
