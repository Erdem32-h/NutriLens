// Önceliklerim ekranı: altı öncelik listelenir, dokunmak seçimi açıp
// kapatır, kayıtlı seçimler işaretli gelir. Profildeki satır ekrana gider.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nutrilens/config/router/route_names.dart';
import 'package:nutrilens/core/providers/locale_provider.dart';
import 'package:nutrilens/core/providers/monetization_provider.dart';
import 'package:nutrilens/core/services/personal_fit_calculator.dart';
import 'package:nutrilens/core/session/app_session.dart';
import 'package:nutrilens/core/theme/app_theme.dart';
import 'package:nutrilens/features/auth/presentation/providers/auth_provider.dart';
import 'package:nutrilens/features/profile/presentation/providers/personal_priorities_provider.dart';
import 'package:nutrilens/features/profile/presentation/screens/personal_priorities_screen.dart';
import 'package:nutrilens/features/profile/presentation/screens/profile_screen.dart';
import 'package:nutrilens/l10n/generated/app_localizations.dart';

const _titles = [
  'Az şeker',
  'Az tuz',
  'Az doymuş yağ',
  'Bol lif',
  'Bol protein',
  'Katkı maddesiz',
];

Future<void> _pump(WidgetTester tester, SharedPreferences prefs) async {
  tester.view.physicalSize = const Size(800, 2000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: MaterialApp(
        theme: AppTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('tr'),
        home: const PersonalPrioritiesScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Set<FitCriterion> _stateOf(WidgetTester tester) => ProviderScope.containerOf(
  tester.element(find.byType(PersonalPrioritiesScreen)),
).read(personalPrioritiesProvider);

void main() {
  late SharedPreferences prefs;

  Future<void> prefsWith(Map<String, Object> values) async {
    SharedPreferences.setMockInitialValues(values);
    prefs = await SharedPreferences.getInstance();
  }

  group('PersonalPrioritiesScreen', () {
    testWidgets('başlık ve altı öncelik görünür', (tester) async {
      await prefsWith({});
      await _pump(tester, prefs);

      expect(find.text('Önceliklerim'), findsOneWidget);
      for (final t in _titles) {
        expect(find.text(t), findsOneWidget, reason: t);
      }
      expect(find.byIcon(Icons.check_rounded), findsNothing);
    });

    testWidgets('dokunmak seçer, ikinci dokunuş kaldırır', (tester) async {
      await prefsWith({});
      await _pump(tester, prefs);

      await tester.tap(find.text('Az şeker'));
      await tester.pumpAndSettle();
      expect(_stateOf(tester), {FitCriterion.lowSugar});
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);

      await tester.tap(find.text('Az şeker'));
      await tester.pumpAndSettle();
      expect(_stateOf(tester), isEmpty);
      expect(find.byIcon(Icons.check_rounded), findsNothing);
    });

    testWidgets('kayıtlı seçimler işaretli açılır', (tester) async {
      await prefsWith({
        'personal_priorities': ['highFiber', 'lowSalt'],
      });
      await _pump(tester, prefs);

      expect(find.byIcon(Icons.check_rounded), findsNWidgets(2));
    });
  });

  testWidgets('profildeki Önceliklerim satırı ekrana gider', (tester) async {
    await prefsWith({});
    PackageInfo.setMockInitialValues(
      appName: 'NutriLens',
      packageName: 'app.nutrilens',
      version: '0.0.0',
      buildNumber: '0',
      buildSignature: '',
    );
    tester.view.physicalSize = const Size(800, 4000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const ProfileScreen()),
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
          sharedPreferencesProvider.overrideWithValue(prefs),
          currentUserProvider.overrideWithValue(null),
          isPremiumProvider.overrideWithValue(false),
          effectiveUserIdProvider.overrideWithValue(null),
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

    await tester.tap(find.text('Önceliklerim'));
    await tester.pumpAndSettle();

    expect(find.text('PRIORITIES'), findsOneWidget);
  });
}
