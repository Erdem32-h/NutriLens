import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nutrilens/config/drift/app_database.dart';
import 'package:nutrilens/core/analytics/analytics_event.dart';
import 'package:nutrilens/core/analytics/analytics_provider.dart';
import 'package:nutrilens/core/providers/locale_provider.dart';
import 'package:nutrilens/core/services/notification_service.dart';
import 'package:nutrilens/core/session/app_session.dart';
import 'package:nutrilens/core/theme/app_theme.dart';
import 'package:nutrilens/features/product/presentation/providers/product_provider.dart';
import 'package:nutrilens/features/profile/presentation/providers/user_metrics_provider.dart';
import 'package:nutrilens/features/weight/presentation/providers/weight_provider.dart';
import 'package:nutrilens/features/weight/presentation/screens/weight_screen.dart';
import 'package:nutrilens/features/weight/presentation/widgets/weight_card.dart';
import 'package:nutrilens/features/weight/presentation/widgets/weight_chart.dart';
import 'package:nutrilens/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../water/water_widget_harness.dart'
    show MockNotificationService, RecordingAnalytics;

void main() {
  late AppDatabase db;
  late MockNotificationService notifications;
  late RecordingAnalytics analytics;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    analytics = RecordingAnalytics();
    registerFallbackValue(<DateTime>[]);
    notifications = MockNotificationService();
    when(() => notifications.requestPermission()).thenAnswer((_) async => true);
    when(() => notifications.cancelWeightReminders()).thenAnswer((_) async {});
    when(
      () => notifications.rescheduleWeightReminders(
        times: any(named: 'times'),
        title: any(named: 'title'),
        body: any(named: 'body'),
      ),
    ).thenAnswer((_) async {});
  });
  tearDown(() => db.close());

  Future<void> seed({
    double? target = 75,
    Map<String, double> entries = const {'2026-11-20': 85, '2026-12-10': 82.4},
  }) async {
    await db
        .into(db.userMetrics)
        .insert(
          UserMetricsCompanion.insert(
            userId: 'u',
            sex: 'male',
            birthYear: 1990,
            heightCm: 180,
            weightKg: entries.values.last,
            targetWeightKg: Value(target),
            activityLevel: 'light',
            updatedAt: DateTime(2026, 12, 10),
          ),
        );
    for (final e in entries.entries) {
      await db
          .into(db.weightEntries)
          .insert(
            WeightEntriesCompanion.insert(
              userId: 'u',
              day: e.key,
              weightKg: e.value,
              targetWeightKg: Value(target),
            ),
          );
    }
  }

  Future<ProviderContainer> pump(
    WidgetTester tester,
    Widget child, {
    String locale = 'tr',
    Map<String, Object> prefsValues = const {
      'health_safety_has_condition': false,
    },
  }) async {
    SharedPreferences.setMockInitialValues(prefsValues);
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        sharedPreferencesProvider.overrideWithValue(prefs),
        effectiveUserIdProvider.overrideWithValue('u'),
        isAuthenticatedProvider.overrideWithValue(false),
        notificationServiceProvider.overrideWithValue(notifications),
        analyticsServiceProvider.overrideWithValue(analytics),
        weightClockProvider.overrideWithValue(() => DateTime(2026, 12, 13, 10)),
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
          home: child is WeightScreen ? child : Scaffold(body: child),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  testWidgets('olcu yoksa kurulum karti', (tester) async {
    await pump(tester, const WeightCard());
    expect(find.text('Kilonu takip et'), findsOneWidget);
  });

  testWidgets('kart: kilo, ilerleme, hedef ve 30 gun degisimi', (tester) async {
    await seed();
    await pump(tester, const WeightCard());
    expect(find.text('82,4 kg'), findsOneWidget);
    expect(find.text('2,6 / 10 kg'), findsOneWidget);
    expect(find.text('Hedef 75 kg · Son 30 gün: −2,6 kg'), findsOneWidget);
  });

  testWidgets('hedef yoksa cubuk yok', (tester) async {
    await seed(target: null);
    await pump(tester, const WeightCard());
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('Ekle: virgullu giris kaydedilir, kalori hedefi guncellenir', (
    tester,
  ) async {
    await seed();
    final container = await pump(tester, const WeightCard());
    final before = container.read(dailyCalorieTargetProvider);
    await tester.tap(find.text('Ekle'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('weightField')), '20');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(find.text('30-300 arasında bir değer gir'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('weightField')), '76,5');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();

    expect(find.text('76,5 kg'), findsOneWidget);
    expect(find.text('8,5 / 10 kg'), findsOneWidget);
    expect(container.read(dailyCalorieTargetProvider), lessThan(before));
    expect(analytics.props[FunnelEvents.weightLogged], {'source': 'card'});
  });

  testWidgets('ekran: duzelt ve sil', (tester) async {
    await seed();
    await pump(tester, const WeightScreen());
    expect(find.byType(WeightChart), findsOneWidget);

    await tester.scrollUntilVisible(find.text('85 kg'), 200);
    await tester.tap(find.text('85 kg'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('weightField')), '86');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(find.text('86 kg'), findsOneWidget);

    await tester.tap(find.text('86 kg'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sil'));
    await tester.pumpAndSettle();
    expect(await db.select(db.weightEntries).get(), hasLength(1));
    expect(find.byType(WeightChart), findsNothing);

    // The last remaining entry offers no delete.
    await tester.tap(find.byType(ListTile).last);
    await tester.pumpAndSettle();
    expect(find.text('Kaydı düzelt'), findsOneWidget);
    expect(find.text('Sil'), findsNothing);
  });

  testWidgets('hedef degisince cubuk yeni hedeften baslar; dusuk hedef notu', (
    tester,
  ) async {
    await seed();
    await pump(tester, const WeightScreen());
    await tester.tap(find.text('Hedefi değiştir'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('weightField')), '55');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(find.text('0 / 27,4 kg'), findsOneWidget);
    expect(find.textContaining('sağlıklı aralığın altında'), findsOneWidget);

    await tester.tap(find.text('Hedefi değiştir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hedefi kaldır'));
    await tester.pumpAndSettle();
    expect(find.text('Hedef belirle'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('hatirlatici son kayda gore haftalik kurulur', (tester) async {
    await seed();
    await pump(tester, const WeightScreen());
    await tester.scrollUntilVisible(find.byType(Switch), 100);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    final times =
        verify(
              () => notifications.rescheduleWeightReminders(
                times: captureAny(named: 'times'),
                title: any(named: 'title'),
                body: any(named: 'body'),
              ),
            ).captured.single
            as List<DateTime>;
    expect(times.first, DateTime(2026, 12, 17, 9));
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
  });

  testWidgets('olcu sihirbazi eski uyarlanmis kalori hedefini siler', (
    tester,
  ) async {
    await seed();
    final container = await pump(tester, const WeightCard());
    await container
        .read(sharedPreferencesProvider)
        .setInt('adaptive_calorie_target_kcal', 1700);
    container.invalidate(adaptedCalorieTargetProvider);
    expect(container.read(adaptedCalorieTargetProvider), 1700);

    await container.read(weightControllerProvider).recordMetrics();
    await tester.pumpAndSettle();
    expect(container.read(adaptedCalorieTargetProvider), isNull);
  });

  for (final locale in ['tr', 'en', 'es', 'pt', 'ar', 'zh']) {
    testWidgets('360 dp ve 1.3x yazida tasma yok ($locale)', (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await seed(target: 55);
      await pump(tester, const WeightCard(), locale: locale);
      expect(tester.takeException(), isNull);
      await pump(tester, const WeightScreen(), locale: locale);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byType(TextButton).first);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      // Unmount here so Riverpod's autoDispose timer runs inside the test.
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 1));
    });
  }

  testWidgets('hedef kilo girmeden once saglik sorusu sorulur; "evet" kalori '
      'acigini kaldirir', (tester) async {
    await seed();
    final container = await pump(
      tester,
      const WeightScreen(),
      prefsValues: const {},
    );
    final withDeficit = container.read(dailyCalorieTargetProvider);

    await tester.tap(find.text('Hedefi değiştir'));
    await tester.pumpAndSettle();
    expect(find.text('Bunlardan biri sende var mı?'), findsOneWidget);
    await tester.tap(find.text('Evet, en az biri var'));
    await tester.pumpAndSettle();

    expect(
      container.read(dailyCalorieTargetProvider),
      greaterThan(withDeficit),
    );
    expect(
      find.textContaining('kalori açığı önermiyoruz', skipOffstage: false),
      findsOneWidget,
    );
  });
}
