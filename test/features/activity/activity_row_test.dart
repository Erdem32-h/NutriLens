import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/config/drift/app_database.dart';
import 'package:nutrilens/core/providers/locale_provider.dart';
import 'package:nutrilens/core/session/app_session.dart';
import 'package:nutrilens/core/theme/app_theme.dart';
import 'package:nutrilens/features/activity/data/health_activity_service.dart';
import 'package:nutrilens/features/activity/domain/daily_activity.dart';
import 'package:nutrilens/features/activity/presentation/providers/activity_provider.dart';
import 'package:nutrilens/features/activity/presentation/widgets/activity_row.dart';
import 'package:nutrilens/features/product/presentation/providers/product_provider.dart';
import 'package:nutrilens/features/profile/presentation/providers/user_metrics_provider.dart';
import 'package:nutrilens/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeHealthActivityService implements HealthActivityService {
  bool grantAuth;
  DailyActivity? today;

  _FakeHealthActivityService({this.grantAuth = true, this.today});

  @override
  Future<bool> requestReadAuthorization() async => grantAuth;

  @override
  Future<DailyActivity?> readTodayActivity(DateTime now) async => today;
}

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

      final fakeHealth = _FakeHealthActivityService(
        grantAuth: true,
        today: DailyActivity(
          steps: 8420,
          activeCaloriesKcal: 340,
          fetchedAt: DateTime(2026, 12, 13, 18),
        ),
      );

      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          sharedPreferencesProvider.overrideWithValue(prefs),
          effectiveUserIdProvider.overrideWithValue('u1'),
          healthActivityServiceProvider.overrideWithValue(fakeHealth),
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

  testWidgets('ActivityRow shows snackbar when permission is denied', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final fakeHealth = _FakeHealthActivityService(grantAuth: false);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          healthActivityServiceProvider.overrideWithValue(fakeHealth),
        ],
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

    await tester.tap(find.byKey(const ValueKey('activity-connect-btn')));
    await tester.pumpAndSettle();

    expect(
      find.text('Sağlık verisi izni verilmedi veya cihazda kullanılamıyor.'),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('activity-connect-btn')), findsOneWidget);
  });

  Future<_FakeHealthActivityService> pumpConnected(
    WidgetTester tester,
    DailyActivity? today,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final health = _FakeHealthActivityService(today: today);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          healthActivityServiceProvider.overrideWithValue(health),
        ],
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
    await tester.tap(find.byKey(const ValueKey('activity-connect-btn')));
    await tester.pumpAndSettle();
    return health;
  }

  testWidgets('okunamayan adım 0 değil – gösterir', (tester) async {
    await pumpConnected(
      tester,
      DailyActivity(
        steps: null,
        activeCaloriesKcal: 340,
        fetchedAt: DateTime(2026, 12, 13, 18),
      ),
    );

    expect(find.text('–'), findsOneWidget);
    expect(find.text('0'), findsNothing);
    expect(find.text('340 kcal'), findsOneWidget);
  });

  testWidgets('menüden yenilenir', (tester) async {
    final health = await pumpConnected(tester, null);
    expect(find.text('Bugün için henüz hareket verisi yok.'), findsOneWidget);

    health.today = DailyActivity(
      steps: 12,
      activeCaloriesKcal: 1,
      fetchedAt: DateTime(2026, 12, 13, 18),
    );
    await tester.tap(find.byKey(const ValueKey('activity-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yenile'));
    await tester.pumpAndSettle();

    expect(find.text('12'), findsOneWidget);
  });

  testWidgets('menüden bağlantı kesilir', (tester) async {
    await pumpConnected(tester, null);

    await tester.tap(find.byKey(const ValueKey('activity-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bağlantıyı kes'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('activity-connect-btn')), findsOneWidget);
  });
}
