import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/config/router/root_navigator_key.dart';
import 'package:nutrilens/core/providers/locale_provider.dart';
import 'package:nutrilens/core/services/ai_consent.dart';
import 'package:nutrilens/core/theme/app_colors.dart';
import 'package:nutrilens/features/profile/presentation/widgets/ai_consent_tile.dart';
import 'package:nutrilens/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  Future<ProviderContainer> pump(
    WidgetTester tester, {
    Locale locale = const Locale('tr'),
  }) async {
    final container = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          navigatorKey: rootNavigatorKey,
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: ThemeData(extensions: const [AppColorsExtension.light]),
          home: const Scaffold(body: AiConsentTile()),
        ),
      ),
    );
    return container;
  }

  testWidgets('asks once, shared by parallel requests, and remembers yes', (
    tester,
  ) async {
    final container = await pump(tester);
    final l10n = lookupAppLocalizations(const Locale('tr'));
    final consent = container.read(aiConsentProvider.notifier);
    final answers = Future.wait([consent.ensure(), consent.ensure()]);
    await tester.pumpAndSettle();
    expect(find.byType(AiConsentDialog), findsOneWidget);
    await tester.tap(find.text(l10n.aiConsentAllow));
    await tester.pumpAndSettle();
    expect(await answers, [true, true]);
    expect(await consent.ensure(), isTrue);
    expect(find.byType(AiConsentDialog), findsNothing);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);

    // Withdrawing means the next request asks again.
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(container.read(aiConsentProvider), isFalse);
    final again = consent.ensure();
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.aiConsentDecline));
    await tester.pumpAndSettle();
    expect(await again, isFalse);
  });

  testWidgets('dismissing the dialog is not permission', (tester) async {
    final container = await pump(tester);
    final answer = container.read(aiConsentProvider.notifier).ensure();
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(await answer, isFalse);
    expect(container.read(aiConsentProvider), isFalse);
  });

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('names who gets the data and fits a small phone ($locale)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final container = await pump(tester, locale: locale);
      container.read(aiConsentProvider.notifier).ensure().ignore();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final body = lookupAppLocalizations(locale).aiConsentBody;
      expect(body, allOf(contains('OpenRouter'), contains('Google')));
      expect(find.text(body), findsOneWidget);
    });
  }
}
