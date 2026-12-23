// Bilgisi eksik ürün: kullanıcı forma atılmaz, eldeki bilgi gösterilir.
// Bilinmeyen hiçbir şey "yok" ya da "0" gibi yazılmaz.
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nutrilens/config/drift/app_database.dart';
import 'package:nutrilens/core/analytics/analytics_event.dart';
import 'package:nutrilens/core/analytics/analytics_provider.dart';
import 'package:nutrilens/core/providers/locale_provider.dart';
import 'package:nutrilens/core/providers/monetization_provider.dart';
import 'package:nutrilens/core/session/app_session.dart';
import 'package:nutrilens/core/theme/app_theme.dart';
import 'package:nutrilens/features/additive/presentation/providers/additive_provider.dart';
import 'package:nutrilens/features/counterfeit/presentation/providers/counterfeit_provider.dart';
import 'package:nutrilens/features/history/presentation/providers/history_provider.dart';
import 'package:nutrilens/features/product/domain/entities/nutriments_entity.dart';
import 'package:nutrilens/features/product/domain/entities/product_entity.dart';
import 'package:nutrilens/features/product/presentation/providers/product_provider.dart';
import 'package:nutrilens/features/product/presentation/screens/product_detail_screen.dart';
import 'package:nutrilens/features/product/presentation/widgets/health_score_bar.dart';
import 'package:nutrilens/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../water/water_widget_harness.dart';

const _barcode = '8690000000001';

const _noIngredients = ProductEntity(
  barcode: _barcode,
  productName: 'Kakaolu gofret',
  brands: 'Ülker',
  nutriments: NutrimentsEntity(energyKcal: 520, sugars: 30),
);

const _noEnergy = ProductEntity(
  barcode: _barcode,
  productName: 'Kakaolu gofret',
  brands: 'Ülker',
  ingredientsText: 'buğday unu, şeker',
  nutriments: NutrimentsEntity(fat: 12),
);

void main() {
  Future<RecordingAnalytics> pump(
    WidgetTester tester,
    ProductEntity? product, {
    bool guest = true,
    Map<String, Object> prefs = const {},
    Locale locale = const Locale('tr'),
    Size size = const Size(430, 2400),
    double textScale = 1,
  }) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    SharedPreferences.setMockInitialValues(prefs);
    final sp = await SharedPreferences.getInstance();
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final analytics = RecordingAnalytics();

    final router = GoRouter(
      initialLocation: '/product/$_barcode',
      routes: [
        GoRoute(
          path: '/product/:barcode',
          builder: (_, _) => const ProductDetailScreen(barcode: _barcode),
          routes: [
            GoRoute(
              path: 'edit',
              builder: (_, _) => const Scaffold(body: Text('FORM')),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          sharedPreferencesProvider.overrideWithValue(sp),
          analyticsServiceProvider.overrideWithValue(analytics),
          isGuestProvider.overrideWithValue(guest),
          effectiveUserIdProvider.overrideWithValue(null),
          isPremiumProvider.overrideWithValue(false),
          productByBarcodeProvider(
            _barcode,
          ).overrideWith((ref) async => product),
          isFavoriteProvider(_barcode).overrideWith((ref) async => false),
          isBlacklistedProvider(_barcode).overrideWith((ref) async => false),
          counterfeitCheckProvider.overrideWith((ref, _) async => null),
          additiveEntitiesByCodesProvider.overrideWith((ref, _) async => []),
        ],
        child: MaterialApp.router(
          theme: AppTheme.light,
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return analytics;
  }

  testWidgets('içindekiler yoksa ürün yine gösterilir ve eksik yazılır', (
    tester,
  ) async {
    final analytics = await pump(tester, _noIngredients);

    expect(find.text('FORM'), findsNothing);
    expect(find.text('Kakaolu gofret'), findsOneWidget);
    expect(find.text('Eksik bilgi: İçindekiler'), findsOneWidget);
    expect(find.text('Sağlık puanı hesaplanamadı.'), findsOneWidget);
    expect(find.text('Günlüğe ekle'), findsOneWidget);
    expect(
      analytics.props[FunnelEvents.productViewed],
      containsPair('is_complete', false),
    );
    expect(analytics.props, isNot(contains(FunnelEvents.scanLookupFailed)));
  });

  testWidgets('içindekiler yoksa katkı ve uygunluk için söz verilmez', (
    tester,
  ) async {
    await pump(
      tester,
      _noIngredients,
      prefs: {
        'health_filters_allergens': ['gluten'],
        'personal_priorities': ['highFiber', 'lowSalt'],
      },
    );

    expect(find.text('Bu üründe katkı maddesi bulunmuyor'), findsNothing);
    expect(find.textContaining('0 · '), findsNothing);
    expect(find.text('Önceliklerine uygun'), findsNothing);
    expect(
      find.text('İçindekiler bilinmediği için katkı maddeleri de bilinmiyor.'),
      findsOneWidget,
    );
  });

  testWidgets('kalori yoksa günlüğe eklenmez ve 0 kcal yazılmaz', (
    tester,
  ) async {
    await pump(tester, _noEnergy);

    expect(find.text('Eksik bilgi: Enerji Değeri'), findsOneWidget);
    expect(find.text('Günlüğe ekle'), findsNothing);

    await tester.tap(find.text('BESİN'));
    await tester.pumpAndSettle();
    expect(find.text('0'), findsNothing);
    expect(find.text('0.0'), findsNothing);
    expect(find.text('12.0'), findsWidgets);
  });

  testWidgets('puansız üründe "daha sağlıklı" karşılaştırması yapılmaz', (
    tester,
  ) async {
    await pump(tester, _noIngredients);
    await tester.tap(find.text('ALTERNATİF'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.textContaining('daha sağlıklı'), findsNothing);
  });

  testWidgets('yalnızca marka eksikse puan gösterilir', (tester) async {
    await pump(
      tester,
      const ProductEntity(
        barcode: _barcode,
        productName: 'Yulaf bar',
        ingredientsText: 'yulaf',
        nutriments: NutrimentsEntity(energyKcal: 380),
        hpScore: 71,
      ),
    );
    expect(find.text('Eksik bilgi: Marka'), findsOneWidget);
    expect(find.text('Sağlık puanı hesaplanamadı.'), findsNothing);
    expect(find.byType(HealthScoreBar), findsOneWidget);
    expect(find.text('Günlüğe ekle'), findsOneWidget);
  });

  testWidgets('üye "Bilgileri tamamla" ile forma gider', (tester) async {
    await pump(tester, _noIngredients, guest: false);
    await tester.tap(find.text('Bilgileri tamamla'));
    await tester.pumpAndSettle();
    expect(find.text('FORM'), findsOneWidget);
  });

  testWidgets('misafir formu doldurmadan önce hesap gerektiğini öğrenir', (
    tester,
  ) async {
    await pump(tester, _noIngredients);
    await tester.tap(find.text('Bilgileri tamamla'));
    await tester.pumpAndSettle();
    expect(find.text('FORM'), findsNothing);
    expect(find.text('Bilgi ekleme için hesap gerekli'), findsOneWidget);
  });

  testWidgets('tam üründe eksik bilgi notu çıkmaz', (tester) async {
    await pump(
      tester,
      const ProductEntity(
        barcode: _barcode,
        productName: 'Yulaf bar',
        brands: 'Eti',
        ingredientsText: 'yulaf',
        nutriments: NutrimentsEntity(energyKcal: 380),
        hpScore: 71,
      ),
    );
    expect(find.textContaining('Eksik bilgi'), findsNothing);
    expect(find.text('Bu üründe katkı maddesi bulunmuyor'), findsOneWidget);
  });

  testWidgets('gösterecek hiçbir şey yoksa eskisi gibi form açılır', (
    tester,
  ) async {
    final analytics = await pump(
      tester,
      const ProductEntity(barcode: _barcode, brands: 'Ülker'),
    );
    expect(find.text('FORM'), findsOneWidget);
    expect(analytics.props[FunnelEvents.scanLookupFailed], {
      'reason': 'incomplete_data',
    });
  });

  testWidgets('not her dilde küçük ekrana sığar', (tester) async {
    for (final locale in AppLocalizations.supportedLocales) {
      await pump(
        tester,
        const ProductEntity(barcode: _barcode, productName: 'Gofret'),
        locale: locale,
        size: const Size(320, 760),
        textScale: 1.5,
      );
      expect(tester.takeException(), isNull, reason: '$locale');
      await tester.pumpWidget(const SizedBox());
    }
  });
}
