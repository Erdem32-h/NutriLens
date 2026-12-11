// Kişisel uygunluk ölçüm olayları:
// - priorities_set: Önceliklerim'de her seçim/kaldırma
// - personal_fit_shown: kart ya da seçim çağrısı ekranda, ekran başına bir kez
// - priorities_cta_tapped: seçim çağrısına dokunuldu
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nutrilens/config/router/route_names.dart';
import 'package:nutrilens/core/analytics/analytics_event.dart';
import 'package:nutrilens/core/analytics/analytics_provider.dart';
import 'package:nutrilens/core/analytics/analytics_service.dart';
import 'package:nutrilens/core/providers/locale_provider.dart';
import 'package:nutrilens/core/services/personal_fit_calculator.dart';
import 'package:nutrilens/core/theme/app_theme.dart';
import 'package:nutrilens/features/product/domain/entities/nutriments_entity.dart';
import 'package:nutrilens/features/profile/presentation/providers/personal_priorities_provider.dart';
import 'package:nutrilens/features/profile/presentation/screens/personal_priorities_screen.dart';
import 'package:nutrilens/features/profile/presentation/widgets/personal_fit_section.dart';
import 'package:nutrilens/l10n/generated/app_localizations.dart';

class _RecordingAnalytics extends AnalyticsService {
  _RecordingAnalytics()
    : super(
        client: null,
        deviceId: null,
        prefs: null,
        enabled: false,
        flushInterval: Duration.zero,
      );

  final events = <(String, Map<String, Object?>)>[];

  @override
  void track(String name, {Map<String, Object?> props = const {}}) =>
      events.add((name, props));

  List<Map<String, Object?>> propsOf(String name) => [
    for (final (n, p) in events)
      if (n == name) p,
  ];
}

late _RecordingAnalytics _analytics;

Future<void> _pumpApp(
  WidgetTester tester,
  Widget home, {
  Map<String, Object> prefs = const {},
}) async {
  SharedPreferences.setMockInitialValues(prefs);
  final sp = await SharedPreferences.getInstance();
  _analytics = _RecordingAnalytics();
  tester.view.physicalSize = const Size(800, 2000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => Scaffold(body: home),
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
      overrides: [
        sharedPreferencesProvider.overrideWithValue(sp),
        analyticsServiceProvider.overrideWithValue(_analytics),
      ],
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
  group('priorities_set', () {
    testWidgets('seçme ve kaldırma ölçüt, yön ve toplamla kaydedilir', (
      tester,
    ) async {
      await _pumpApp(tester, const PersonalPrioritiesScreen());

      await tester.tap(find.text('Az şeker'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bol lif'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Az şeker'));
      await tester.pumpAndSettle();

      expect(_analytics.propsOf(FunnelEvents.prioritiesSet), [
        {'criterion': 'lowSugar', 'selected': true, 'count': 1},
        {'criterion': 'highFiber', 'selected': true, 'count': 2},
        {'criterion': 'lowSugar', 'selected': false, 'count': 1},
      ]);
    });
  });

  group('personal_fit_shown', () {
    testWidgets('kart görünce seviye ve yüzeyle bir kez kaydedilir', (
      tester,
    ) async {
      await _pumpApp(
        tester,
        const PersonalFitSection(
          surface: PersonalFitSurface.product,
          per100g: NutrimentsEntity(sugars: 23),
        ),
        prefs: {
          'personal_priorities': ['lowSugar'],
        },
      );

      expect(_analytics.propsOf(FunnelEvents.personalFitShown), [
        {'level': 'caution', 'surface': 'product'},
      ]);

      // A rebuild (priorities changed elsewhere) must not log it again.
      ProviderScope.containerOf(
        tester.element(find.byType(Scaffold).first),
      ).read(personalPrioritiesProvider.notifier).toggle(FitCriterion.lowSalt);
      await tester.pumpAndSettle();

      expect(_analytics.propsOf(FunnelEvents.personalFitShown), hasLength(1));
    });

    testWidgets('uygun değil seviyesi kaydedilir', (tester) async {
      await _pumpApp(
        tester,
        const PersonalFitSection(
          surface: PersonalFitSurface.meal,
          per100g: NutrimentsEntity(),
          ingredientsText: 'pirinç, tereyağı',
        ),
        prefs: {
          'health_filters_allergens': ['lactose'],
        },
      );

      expect(_analytics.propsOf(FunnelEvents.personalFitShown), [
        {'level': 'notSuitable', 'surface': 'meal'},
      ]);
    });

    testWidgets('kart gizliyse kaydedilmez', (tester) async {
      await _pumpApp(
        tester,
        const PersonalFitSection(
          surface: PersonalFitSurface.product,
          per100g: NutrimentsEntity(sugars: 10),
        ),
        prefs: {
          'personal_priorities': ['lowSalt'],
        },
      );

      expect(_analytics.propsOf(FunnelEvents.personalFitShown), isEmpty);
    });
  });

  group('priorities_cta_tapped', () {
    testWidgets('seçim çağrısı gösterilir ve dokunuş yüzeyle kaydedilir', (
      tester,
    ) async {
      await _pumpApp(
        tester,
        const PersonalFitSection(
          surface: PersonalFitSurface.meal,
          per100g: NutrimentsEntity(sugars: 10),
        ),
      );

      expect(_analytics.propsOf(FunnelEvents.personalFitShown), [
        {'level': 'prompt', 'surface': 'meal'},
      ]);

      await tester.tap(
        find.text('Önceliklerini seç, ürünün sana uygunluğunu gör'),
      );
      await tester.pumpAndSettle();

      expect(_analytics.propsOf(FunnelEvents.prioritiesCtaTapped), [
        {'surface': 'meal'},
      ]);
    });
  });
}
