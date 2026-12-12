// "Senin için" uygunluk kartı: öncelik/filtre yoksa seçim çağrısı, varsa
// seviye + puan + en fazla iki sebep, sert çakışmada puansız "uygun değil",
// değerlendirilecek veri yoksa hiçbir şey.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nutrilens/config/router/route_names.dart';
import 'package:nutrilens/core/providers/locale_provider.dart';
import 'package:nutrilens/core/services/personal_fit_calculator.dart';
import 'package:nutrilens/core/theme/app_theme.dart';
import 'package:nutrilens/features/product/domain/entities/nutriments_entity.dart';
import 'package:nutrilens/features/profile/presentation/widgets/personal_fit_section.dart';
import 'package:nutrilens/l10n/generated/app_localizations.dart';

Future<void> _pump(
  WidgetTester tester, {
  Map<String, Object> prefs = const {},
  NutrimentsEntity per100g = const NutrimentsEntity(),
  String? ingredientsText,
  List<String> additivesTags = const [],
  Set<FitCriterion> excluded = const {},
}) async {
  SharedPreferences.setMockInitialValues(prefs);
  final sp = await SharedPreferences.getInstance();
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => Scaffold(
          body: PersonalFitSection(
            surface: PersonalFitSurface.product,
            per100g: per100g,
            ingredientsText: ingredientsText,
            additivesTags: additivesTags,
            excludedCriteria: excluded,
          ),
        ),
      ),
      GoRoute(
        path: '/priorities',
        name: RouteNames.personalPriorities,
        builder: (_, _) => const Scaffold(body: Text('PRIORITIES')),
      ),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(sp)],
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
}

void main() {
  testWidgets('öncelik ve filtre yoksa seçim çağrısı görünür ve ekrana gider', (
    tester,
  ) async {
    await _pump(tester, per100g: const NutrimentsEntity(sugars: 30));

    final cta = find.text('Önceliklerini seç, ürünün sana uygunluğunu gör');
    expect(cta, findsOneWidget);

    await tester.tap(cta);
    await tester.pumpAndSettle();
    expect(find.text('PRIORITIES'), findsOneWidget);
  });

  testWidgets('yüksek şeker → Dikkat, puan ve sebep', (tester) async {
    await _pump(
      tester,
      prefs: {
        'personal_priorities': ['lowSugar'],
      },
      per100g: const NutrimentsEntity(sugars: 23),
    );

    expect(find.text('Senin için'), findsOneWidget);
    expect(find.text('Dikkat'), findsOneWidget);
    expect(find.text('0/100'), findsOneWidget);
    expect(find.text('Az şeker: 23 g / 100 g'), findsOneWidget);
  });

  testWidgets('düşük şeker → uygun, 100/100', (tester) async {
    await _pump(
      tester,
      prefs: {
        'personal_priorities': ['lowSugar'],
      },
      per100g: const NutrimentsEntity(sugars: 2.5),
    );

    expect(find.text('Önceliklerine uygun'), findsOneWidget);
    expect(find.text('100/100'), findsOneWidget);
    expect(find.text('Az şeker: 2,5 g / 100 g'), findsOneWidget);
  });

  testWidgets('alerjen eşleşmesi → uygun değil, puan yok', (tester) async {
    await _pump(
      tester,
      prefs: {
        'personal_priorities': ['lowSugar'],
        'health_filters_allergens': ['lactose'],
      },
      per100g: const NutrimentsEntity(sugars: 2),
      ingredientsText: 'şeker, süt tozu',
    );

    expect(find.text('Sana uygun değil'), findsOneWidget);
    expect(find.text('İçeriyor: Laktoz'), findsOneWidget);
    expect(find.textContaining('/100'), findsNothing);
  });

  testWidgets('öncelik var ama veri yoksa kart görünmez', (tester) async {
    await _pump(
      tester,
      prefs: {
        'personal_priorities': ['lowSalt'],
      },
      per100g: const NutrimentsEntity(sugars: 10),
    );

    expect(find.text('Senin için'), findsNothing);
    expect(
      find.text('Önceliklerini seç, ürünün sana uygunluğunu gör'),
      findsNothing,
    );
  });

  testWidgets('en fazla iki sebep, önce kırmızı ve sarı', (tester) async {
    await _pump(
      tester,
      prefs: {
        'personal_priorities': ['lowSugar', 'lowSalt', 'highFiber'],
      },
      per100g: const NutrimentsEntity(sugars: 2, salt: 1, fiber: 1),
    );

    expect(find.text('Bol lif: 1 g / 100 g'), findsOneWidget);
    expect(find.text('Az tuz: 1 g / 100 g'), findsOneWidget);
    expect(find.text('Az şeker: 2 g / 100 g'), findsNothing);
  });

  testWidgets('katkı maddesi sebebi sayıyla yazılır', (tester) async {
    await _pump(
      tester,
      prefs: {
        'personal_priorities': ['avoidAdditives'],
      },
      ingredientsText: 'domates, e330, e202',
      additivesTags: ['en:e330', 'en:e202'],
    );

    expect(find.text('2 katkı maddesi'), findsOneWidget);
  });

  testWidgets('hariç tutulan ölçüt değerlendirilmez', (tester) async {
    await _pump(
      tester,
      prefs: {
        'personal_priorities': ['avoidAdditives'],
      },
      ingredientsText: 'pirinç, tavuk, tuz',
      excluded: {FitCriterion.avoidAdditives},
    );

    expect(find.text('Senin için'), findsNothing);
  });

  testWidgets('sert çakışmaların hepsi yazılır, ikiyle sınırlanmaz', (
    tester,
  ) async {
    await _pump(
      tester,
      prefs: {
        'health_filters_allergens': ['lactose', 'soy', 'egg'],
      },
      ingredientsText: 'süt tozu, soya lesitini, yumurta',
    );

    expect(find.text('İçeriyor: Laktoz'), findsOneWidget);
    expect(find.text('İçeriyor: Soya'), findsOneWidget);
    expect(find.text('İçeriyor: Yumurta'), findsOneWidget);
  });

  testWidgets('diyet çakışması "İçeriyor: Vegan" diye yazılmaz', (
    tester,
  ) async {
    await _pump(
      tester,
      prefs: {
        'health_filters_diets': ['vegan'],
      },
      ingredientsText: 'şeker, süt tozu',
    );

    expect(find.text('Vegan: uygun değil'), findsOneWidget);
    expect(find.text('İçeriyor: Vegan'), findsNothing);
  });

  testWidgets('gluten hem alerjen hem diyet seçiliyse bir kez yazılır', (
    tester,
  ) async {
    await _pump(
      tester,
      prefs: {
        'health_filters_allergens': ['gluten'],
        'health_filters_diets': ['gluten'],
      },
      ingredientsText: 'buğday unu',
    );

    expect(find.text('İçeriyor: Gluten'), findsOneWidget);
  });
}
