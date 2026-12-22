import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/config/drift/app_database.dart';
import 'package:nutrilens/core/analytics/analytics_provider.dart';
import 'package:nutrilens/core/providers/locale_provider.dart';
import 'package:nutrilens/core/providers/monetization_provider.dart';
import 'package:nutrilens/core/services/health_safety_store.dart';
import 'package:nutrilens/core/session/app_session.dart';
import 'package:nutrilens/core/theme/app_theme.dart';
import 'package:nutrilens/features/fasting/presentation/providers/fasting_provider.dart';
import 'package:nutrilens/features/fasting/presentation/screens/fasting_screen.dart';
import 'package:nutrilens/features/product/presentation/providers/product_provider.dart';
import 'package:nutrilens/features/profile/presentation/screens/metrics_wizard_screen.dart';
import 'package:nutrilens/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../water/water_widget_harness.dart' show RecordingAnalytics;

/// The health question in every language on a small phone with large text:
/// its two answers are the longest buttons in the app.
void main() {
  Future<ProviderContainer> pump(
    WidgetTester tester,
    Widget screen,
    String locale,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        sharedPreferencesProvider.overrideWithValue(prefs),
        effectiveUserIdProvider.overrideWithValue('u'),
        isPremiumProvider.overrideWithValue(false),
        analyticsServiceProvider.overrideWithValue(RecordingAnalytics()),
        fastingClockProvider.overrideWithValue(() => DateTime(2027, 6, 1, 12)),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light,
          locale: Locale(locale),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.3)),
            child: child!,
          ),
          home: screen,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  for (final locale in AppLocalizations.supportedLocales) {
    final code = locale.languageCode;

    testWidgets('$code: wizard step', (tester) async {
      await pump(tester, const MetricsWizardScreen(), code);
      final l10n = await AppLocalizations.delegate.load(locale);
      await tester.tap(find.text(l10n.metricsSexFemale));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('metricsSexNext')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('metricsAgeField')), '30');
      await tester.enterText(
        find.byKey(const Key('metricsHeightField')),
        '165',
      );
      await tester.enterText(find.byKey(const Key('metricsWeightField')), '70');
      await tester.tap(find.byKey(const Key('metricsBodyNext')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(l10n.healthSafetyYes));
      await tester.tap(find.text(l10n.healthSafetyYes));
      await tester.pumpAndSettle();

      expect(find.text(l10n.healthSafetyTitle), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('$code: fasting dialog and note', (tester) async {
      final container = await pump(tester, const FastingScreen(), code);
      final l10n = await AppLocalizations.delegate.load(locale);
      await tester.ensureVisible(find.text(l10n.fastingStart));
      await tester.tap(find.text(l10n.fastingStart));
      await tester.pumpAndSettle();
      expect(find.text(l10n.healthSafetyConditions), findsOneWidget);
      await tester.tap(find.text(l10n.healthSafetyYes));
      await tester.pumpAndSettle();

      expect(container.read(healthSafetyProvider), isTrue);
      expect(find.text(l10n.healthSafetyFastingNote), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 1));
    });
  }
}
