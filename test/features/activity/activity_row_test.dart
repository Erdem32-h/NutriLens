import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/config/drift/app_database.dart';
import 'package:nutrilens/core/providers/locale_provider.dart';
import 'package:nutrilens/core/session/app_session.dart';
import 'package:nutrilens/core/theme/app_theme.dart';
import 'package:nutrilens/features/activity/domain/health_data.dart';
import 'package:nutrilens/features/activity/presentation/providers/activity_provider.dart';
import 'package:nutrilens/features/activity/presentation/widgets/activity_row.dart';
import 'package:nutrilens/features/product/presentation/providers/product_provider.dart';
import 'package:nutrilens/features/profile/presentation/providers/user_metrics_provider.dart';
import 'package:nutrilens/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_health_data_service.dart';

void main() {
  testWidgets(
    'ActivityRow connects, renders steps & burned kcal with info-only note, and never alters calorie target',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      await db
          .into(db.userMetrics)
          .insert(
            UserMetricsCompanion.insert(
              userId: 'u1',
              sex: 'male',
              birthYear: 1990,
              heightCm: 180,
              weightKg: 80,
              activityLevel: 'light',
              updatedAt: DateTime(2026, 12, 13),
            ),
          );

      final fakeHealth = FakeHealthDataService(
        daily: {
          HealthMetric.steps: {DateTime(2026, 12, 13): 8420},
          HealthMetric.activeKcal: {DateTime(2026, 12, 13): 339.6},
        },
      );

      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          sharedPreferencesProvider.overrideWithValue(prefs),
          effectiveUserIdProvider.overrideWithValue('u1'),
          healthDataServiceProvider.overrideWithValue(fakeHealth),
          activityClockProvider.overrideWithValue(
            () => DateTime(2026, 12, 13, 18),
          ),
        ],
      );
      addTearDown(container.dispose);

      // Baseline calorie target before connecting Health.
      await container.read(userMetricsProvider.future);
      final targetBefore = container.read(dailyCalorieTargetProvider);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.light,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('tr'),
            home: const Scaffold(body: ActivityRow()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('activity-connect-btn')),
        findsOneWidget,
      );
      // Health access has to be named where it is asked for (App Store 2.5.1).
      expect(find.textContaining('salt okuma'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('activity-connect-btn')));
      await tester.pumpAndSettle();
      // Nothing is asked of the system before saying what will be read.
      expect(find.text('Neleri okuyacağız?'), findsOneWidget);
      expect(fakeHealth.requests, 0);
      await tester.tap(find.byKey(const ValueKey('health-access-continue')));
      await tester.pumpAndSettle();

      expect(find.text('8.420'), findsOneWidget);
      expect(find.text('340 kcal'), findsOneWidget);
      expect(
        find.text('Yemek bütçesine eklenmez, yalnızca bilgi amaçlıdır.'),
        findsOneWidget,
      );

      // Product rule (2026-12-13): burned calories never increase daily budget.
      expect(container.read(dailyCalorieTargetProvider), targetBefore);
    },
  );

  const connectButton = ValueKey('activity-connect-btn');
  const goOn = ValueKey('health-access-continue');
  final today = DateTime(2026, 12, 13);

  /// [accessVersion] null is someone who connected before it was stored.
  Future<void> pump(
    WidgetTester tester,
    FakeHealthDataService health, {
    bool connected = true,
    int? accessVersion = currentHealthAccess,
    TargetPlatform platform = TargetPlatform.android,
    bool keepPrefs = false,
    Locale locale = const Locale('tr'),
    double textScale = 1,
  }) async {
    if (!keepPrefs) {
      SharedPreferences.setMockInitialValues({
        if (connected) 'activity_health_connected': true,
        'activity_health_access_version': ?accessVersion,
      });
    }
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          healthDataServiceProvider.overrideWithValue(health),
          activityClockProvider.overrideWithValue(
            () => DateTime(2026, 12, 13, 18),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light.copyWith(platform: platform),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: locale,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: const Scaffold(body: ActivityRow()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  FakeHealthDataService walked() => FakeHealthDataService(
    daily: {
      HealthMetric.steps: {today: 8420},
    },
  );

  group('connecting', () {
    testWidgets('"not now" asks nothing and connects nothing', (tester) async {
      final health = walked();
      await pump(tester, health, connected: false, accessVersion: null);
      await tap(tester, find.byKey(connectButton));
      await tap(tester, find.text('Şimdi değil'));
      expect(health.requests, 0);
      expect(find.byKey(connectButton), findsOneWidget);
    });

    testWidgets('a refusal says so and stays unconnected', (tester) async {
      await pump(
        tester,
        FakeHealthDataService(grant: false),
        connected: false,
        accessVersion: null,
      );
      await tap(tester, find.byKey(connectButton));
      await tap(tester, find.byKey(goOn));
      expect(
        find.text('Sağlık verisi izni verilmedi veya cihazda kullanılamıyor.'),
        findsOneWidget,
      );
      expect(find.byKey(connectButton), findsOneWidget);
    });

    testWidgets('Android says where to turn on what stayed off', (
      tester,
    ) async {
      await pump(
        tester,
        walked()..missing = true,
        connected: false,
        accessVersion: null,
      );
      await tap(tester, find.byKey(connectButton));
      await tap(tester, find.byKey(goOn));
      expect(find.textContaining('Health Connect › NutriLens'), findsOneWidget);
      expect(find.text('8.420'), findsOneWidget);
    });

    testWidgets('names Apple Health on an iPhone', (tester) async {
      await pump(
        tester,
        walked(),
        connected: false,
        accessVersion: null,
        platform: TargetPlatform.iOS,
      );
      await tap(tester, find.byKey(connectButton));
      expect(find.text('Apple Health'), findsOneWidget);
      expect(find.text('Health Connect'), findsNothing);
    });

    testWidgets('someone new gets no offer afterwards', (tester) async {
      await pump(tester, walked(), connected: false, accessVersion: null);
      await tap(tester, find.byKey(connectButton));
      await tap(tester, find.byKey(goOn));
      expect(find.text('8.420'), findsOneWidget);
      expect(find.text('Uyku, nabız ve antrenmanı da göster'), findsNothing);
    });
  });

  group('someone who connected before sleep and pulse existed', () {
    final offer = find.text('Uyku, nabız ve antrenmanı da göster');
    final menuEntry = find.text('Uyku, nabız ve antrenmanı ekle');

    testWidgets('is offered them until dismissed; the menu keeps the way in', (
      tester,
    ) async {
      final health = walked();
      await pump(tester, health, accessVersion: null);
      expect(offer, findsOneWidget);
      expect(health.requests, 0);

      await tap(tester, find.byKey(const ValueKey('health-offer-dismiss')));
      expect(offer, findsNothing);
      await pump(tester, health, keepPrefs: true);
      expect(offer, findsNothing);

      await tap(tester, find.byKey(const ValueKey('activity-menu')));
      expect(menuEntry, findsOneWidget);
    });

    testWidgets('keeps the steps after refusing the new ones', (tester) async {
      final health = walked()..grant = false;
      await pump(tester, health, accessVersion: null);
      await tap(tester, find.byKey(const ValueKey('health-offer-add')));
      await tap(tester, find.byKey(goOn));
      expect(health.requests, 1);
      expect(find.text('8.420'), findsOneWidget);
      expect(offer, findsNothing);
    });
  });

  testWidgets('the menu offers access again only when some is missing', (
    tester,
  ) async {
    final entry = find.text('Uyku, nabız ve antrenmanı ekle');
    await pump(tester, walked());
    await tap(tester, find.byKey(const ValueKey('activity-menu')));
    expect(entry, findsNothing);

    await pump(tester, walked()..missing = true);
    await tap(tester, find.byKey(const ValueKey('activity-menu')));
    expect(entry, findsOneWidget);
  });

  // An iPhone splits a sample over two days and can leave a fraction.
  testWidgets('steps are whole', (tester) async {
    await pump(
      tester,
      FakeHealthDataService(
        daily: {
          HealthMetric.steps: {today: 5231.4826},
        },
      ),
    );
    expect(find.text('5.231'), findsOneWidget);
  });

  testWidgets('okunamayan adım 0 değil – gösterir', (tester) async {
    await pump(
      tester,
      FakeHealthDataService(
        daily: {
          HealthMetric.activeKcal: {today: 340},
        },
      ),
    );

    expect(find.text('–'), findsOneWidget);
    expect(find.text('0'), findsNothing);
    expect(find.text('340 kcal'), findsOneWidget);
  });

  testWidgets('menüden yenilenir', (tester) async {
    final health = FakeHealthDataService();
    await pump(tester, health);
    expect(find.text('Bugün için henüz hareket verisi yok.'), findsOneWidget);

    health.daily = {
      HealthMetric.steps: {today: 12},
    };
    await tap(tester, find.byKey(const ValueKey('activity-menu')));
    await tap(tester, find.text('Yenile'));

    expect(find.text('12'), findsOneWidget);
  });

  testWidgets('menüden bağlantı kesilir', (tester) async {
    await pump(tester, walked());
    await tap(tester, find.byKey(const ValueKey('activity-menu')));
    await tap(tester, find.text('Bağlantıyı kes'));

    expect(find.byKey(connectButton), findsOneWidget);
    expect(find.text('8.420'), findsNothing);
  });

  group('sleep and resting heart rate', () {
    final yesterday = DateTime(2026, 12, 12);
    FakeHealthDataService slept({
      double? minutes,
      DailyValues pulse = const {},
    }) => FakeHealthDataService(
      daily: {
        HealthMetric.sleep: {today: ?minutes},
        HealthMetric.restingHeartRate: pulse,
      },
    );

    testWidgets('stand under the steps', (tester) async {
      await pump(tester, slept(minutes: 432, pulse: {today: 58.4}));
      expect(find.text('Dün gece uyku'), findsOneWidget);
      expect(find.text('7 sa 12 dk'), findsOneWidget);
      expect(find.text('Dinlenik nabız'), findsOneWidget);
      expect(find.text('58 atım/dk'), findsOneWidget);
    });

    testWidgets('line up with the steps and calories above', (tester) async {
      final health = slept(minutes: 432, pulse: {today: 58});
      health.daily = {
        ...health.daily,
        HealthMetric.steps: {today: 8420},
        HealthMetric.activeKcal: {today: 340},
      };
      await pump(tester, health);
      double left(String text) => tester.getTopLeft(find.text(text)).dx;
      expect(left('7 sa 12 dk'), left('8.420'));
      expect(left('58 atım/dk'), left('340 kcal'));
    });

    testWidgets('one of them alone leaves no empty label', (tester) async {
      await pump(tester, slept(pulse: {today: 58}));
      expect(find.text('Dün gece uyku'), findsNothing);
      expect(find.text('58 atım/dk'), findsOneWidget);
    });

    testWidgets('neither leaves no row', (tester) async {
      await pump(tester, walked());
      expect(find.text('Dün gece uyku'), findsNothing);
      expect(find.textContaining('Dinlenik nabız'), findsNothing);
    });

    testWidgets('an older pulse says which day it is from', (tester) async {
      await pump(tester, slept(pulse: {yesterday: 60}));
      expect(find.text('Dinlenik nabız · Dün'), findsOneWidget);
    });

    for (final locale in const [Locale('es'), Locale('ar')]) {
      testWidgets('fit a small screen with large text ($locale)', (
        tester,
      ) async {
        await tester.binding.setSurfaceSize(const Size(360, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await pump(
          tester,
          FakeHealthDataService(
            daily: {
              HealthMetric.steps: {today: 18420},
              HealthMetric.activeKcal: {today: 1340},
              HealthMetric.sleep: {today: 599},
              HealthMetric.restingHeartRate: {yesterday: 104},
            },
          ),
          accessVersion: null,
          locale: locale,
          textScale: 1.3,
        );
        expect(tester.takeException(), isNull);
      });
    }
  });
}
