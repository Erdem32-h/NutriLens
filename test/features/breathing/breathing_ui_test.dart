import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nutrilens/config/drift/app_database.dart';
import 'package:nutrilens/config/router/route_names.dart';
import 'package:nutrilens/core/analytics/analytics_provider.dart';
import 'package:nutrilens/core/providers/locale_provider.dart';
import 'package:nutrilens/core/services/notification_service.dart';
import 'package:nutrilens/core/session/app_session.dart';
import 'package:nutrilens/core/theme/app_theme.dart';
import 'package:nutrilens/features/breathing/domain/breathing_method.dart';
import 'package:nutrilens/features/breathing/presentation/providers/breathing_provider.dart';
import 'package:nutrilens/features/breathing/presentation/screens/breathing_screen.dart';
import 'package:nutrilens/features/breathing/presentation/screens/breathing_session_screen.dart';
import 'package:nutrilens/features/breathing/presentation/widgets/breathing_card.dart';
import 'package:nutrilens/features/product/presentation/providers/product_provider.dart';
import 'package:nutrilens/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../water/water_widget_harness.dart'
    show MockNotificationService, RecordingAnalytics;

void main() {
  late AppDatabase db;
  late List<bool> awake;

  setUpAll(() => registerFallbackValue(<DateTime>[]));
  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    awake = [];
  });
  tearDown(() => db.close());

  Future<ProviderContainer> pump(
    WidgetTester tester, {
    String location = '/',
    Map<String, Object> prefs = const {'breathing_safety_seen': true},
    Locale locale = const Locale('tr'),
    Size size = const Size(400, 1400),
  }) async {
    SharedPreferences.setMockInitialValues(prefs);
    final store = await SharedPreferences.getInstance();
    final notifications = MockNotificationService();
    when(
      () => notifications.cancelBreathingReminders(),
    ).thenAnswer((_) async {});
    when(() => notifications.requestPermission()).thenAnswer((_) async => true);
    when(
      () => notifications.rescheduleBreathingReminders(
        times: any(named: 'times'),
        title: any(named: 'title'),
        body: any(named: 'body'),
      ),
    ).thenAnswer((_) async {});
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final router = GoRouter(
      initialLocation: location,
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: BreathingCard()),
          routes: [
            GoRoute(
              path: 'breathing',
              name: RouteNames.breathing,
              builder: (_, _) => const BreathingScreen(),
            ),
            GoRoute(
              path: 'session',
              name: RouteNames.breathingSession,
              builder: (_, _) => const BreathingSessionScreen(),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        sharedPreferencesProvider.overrideWithValue(store),
        effectiveUserIdProvider.overrideWithValue('u'),
        notificationServiceProvider.overrideWithValue(notifications),
        analyticsServiceProvider.overrideWithValue(RecordingAnalytics()),
        keepAwakeProvider.overrideWithValue((on) async => awake.add(on)),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          theme: AppTheme.light,
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    // A running set never settles.
    for (var i = 0; i < 4; i++) {
      await tester.pump();
    }
    return container;
  }

  Future<int> sets(ProviderContainer container) =>
      container.read(breathingTodayProvider.future);

  const session = '/session';
  const method478 = {
    'breathing_safety_seen': true,
    'breathing_method': 'fourSevenEight',
  };

  testWidgets('evreler sırayla gösterilir, biten set sayılır', (tester) async {
    final container = await pump(tester, location: session, prefs: method478);
    expect(find.text('Nefes al'), findsOneWidget);
    expect(awake, [true]);

    await tester.pump(const Duration(seconds: 5));
    expect(find.text('Tut'), findsOneWidget);
    await tester.pump(const Duration(seconds: 7));
    expect(find.text('Nefes ver'), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
    expect(find.text('Tur 2 / 4'), findsOneWidget);
    expect(await sets(container), 0);

    await tester.pump(const Duration(seconds: 60));
    await tester.pumpAndSettle();

    expect(find.text('Set tamamlandı'), findsOneWidget);
    expect(find.text('1 / 5 set'), findsOneWidget);
    expect(await sets(container), 1);
    expect(awake, [true, false]);
  });

  testWidgets('bir set daha ikinci seti sayar', (tester) async {
    final container = await pump(tester, location: session, prefs: method478);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 80));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Bir set daha'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Nefes al'), findsOneWidget);
    await tester.pump(const Duration(seconds: 80));
    await tester.pumpAndSettle();

    expect(await sets(container), 2);
  });

  testWidgets('arka plana atılan set sayılmaz', (tester) async {
    final container = await pump(tester, location: session, prefs: method478);
    await tester.pump(const Duration(seconds: 5));

    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump(const Duration(seconds: 100));

    expect(find.textContaining('yarıda kaldı'), findsOneWidget);
    expect(await sets(container), 0);
    expect(awake.last, isFalse);

    await tester.tap(find.text('Baştan başla'));
    await tester.pump();
    expect(find.text('Tur 1 / 4'), findsOneWidget);
  });

  testWidgets('kapatılan set sayılmaz, ekran kilidi bırakılır', (tester) async {
    final container = await pump(tester, location: session, prefs: method478);
    await tester.pump(const Duration(seconds: 5));

    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();

    expect(find.byType(BreathingCard), findsOneWidget);
    expect(await sets(container), 0);
    expect(awake.last, isFalse);
  });

  testWidgets('uyarı ilk sette bir kez çıkar, onaysız başlamaz', (
    tester,
  ) async {
    final container = await pump(tester, location: session, prefs: const {});
    await tester.pumpAndSettle();
    expect(find.text('Başlamadan önce'), findsOneWidget);
    expect(awake, isEmpty);

    await tester.tap(find.text('Anladım'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Başlamadan önce'), findsNothing);
    expect(awake, [true]);
    expect(container.read(breathingSettingsStoreProvider).safetySeen, isTrue);
  });

  testWidgets('uyarı onaylanmadan kapatılırsa ekran da kapanır', (
    tester,
  ) async {
    final container = await pump(tester, location: session, prefs: const {});
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();

    expect(find.byType(BreathingCard), findsOneWidget);
    expect(container.read(breathingSettingsStoreProvider).safetySeen, isFalse);
  });

  testWidgets('kart son yöntemi tek dokunuşla başlatır', (tester) async {
    await pump(tester, prefs: method478);
    expect(find.text('Nefes egzersizi'), findsOneWidget);
    expect(find.text('0 / 5 set · Uykuya geçiş'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('breathing-card-start')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(BreathingSessionScreen), findsOneWidget);
    expect(find.text('Tur 1 / 4'), findsOneWidget);
  });

  testWidgets('yöntem, kolay ritim, hedef ve hatırlatma kaydedilir', (
    tester,
  ) async {
    final container = await pump(tester, location: '/breathing');
    expect(find.text('Kolay ritim'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('breathing-method-box')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kolay ritim'));
    await tester.pumpAndSettle();
    expect(find.textContaining('4-4-4-4'), findsOneWidget);

    await tester.tap(find.byTooltip('Hedefi artır'));
    await tester.pumpAndSettle();
    expect(find.text('0 / 6 set'), findsOneWidget);

    expect(find.text('Hatırlatma saati'), findsNothing);
    await tester.tap(find.text('Nefes hatırlatıcısı'));
    await tester.pumpAndSettle();
    expect(find.text('Hatırlatma saati'), findsOneWidget);

    expect(container.read(breathingSettingsProvider), (
      goal: 6,
      method: BreathingMethod.box,
      easy: true,
      reminderEnabled: true,
      reminderMinute: 20 * 60,
    ));
  });

  // The test device is on a 12-hour clock, where Flutter's picker rejects a
  // typed 21 although Turkish shows 24-hour times.
  testWidgets('saat seçiciye 24 saatlik düzende yazılabilir', (tester) async {
    final container = await pump(
      tester,
      location: '/breathing',
      prefs: const {'breathing_reminder_enabled': true},
    );
    await tester.tap(find.text('Hatırlatma saati'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.keyboard_outlined));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '21');
    await tester.enterText(find.byType(TextFormField).last, '15');
    await tester.tap(find.text('Tamam'));
    await tester.pumpAndSettle();

    expect(
      container.read(breathingSettingsProvider).reminderMinute,
      21 * 60 + 15,
    );
    expect(find.text('21:15'), findsOneWidget);
  });

  for (final locale in AppLocalizations.supportedLocales) {
    for (final location in ['/', '/breathing', session]) {
      testWidgets('$locale $location: küçük ekranda taşmaz', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.4;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pump(
          tester,
          location: location,
          locale: locale,
          size: const Size(320, 640),
          prefs: const {
            'breathing_safety_seen': true,
            'breathing_method': 'longExhale',
            'breathing_reminder_enabled': true,
          },
        );
        if (location == '/breathing') {
          await tester.drag(find.byType(ListView), const Offset(0, -2000));
          await tester.pumpAndSettle();
        }
        expect(tester.takeException(), isNull);
      });
    }
  }
}
