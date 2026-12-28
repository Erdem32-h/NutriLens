import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/config/drift/app_database.dart';
import 'package:nutrilens/core/providers/locale_provider.dart';
import 'package:nutrilens/core/session/app_session.dart';
import 'package:nutrilens/features/activity/data/activity_settings_store.dart';
import 'package:nutrilens/features/activity/domain/health_data.dart';
import 'package:nutrilens/features/activity/presentation/providers/activity_provider.dart';
import 'package:nutrilens/features/meals/presentation/providers/meal_chart_provider.dart';
import 'package:nutrilens/features/product/presentation/providers/product_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_health_data_service.dart';

void main() {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  DateTime ago(int days) => DateTime(now.year, now.month, now.day - days);

  Future<ProviderContainer> container(
    FakeHealthDataService health, {
    bool connected = true,
  }) async {
    SharedPreferences.setMockInitialValues({
      if (connected) 'activity_health_connected': true,
    });
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        effectiveUserIdProvider.overrideWithValue('user-1'),
        sharedPreferencesProvider.overrideWithValue(prefs),
        healthDataServiceProvider.overrideWithValue(health),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await db.close();
    });
    return container;
  }

  test('nothing is read before connecting', () async {
    final health = FakeHealthDataService(
      daily: {
        HealthMetric.steps: {today: 4200},
      },
    );
    final c = await container(health, connected: false);
    expect(await c.read(recentHealthProvider.future), isNull);
    expect(
      await c.read(periodHealthProvider(HealthMetric.steps).future),
      isNull,
    );
    expect(await c.read(periodWorkoutsProvider.future), isNull);
    expect(await c.read(healthMissingAccessProvider.future), isFalse);
    expect(health.reads, 0);
    expect(health.requests, 0);
  });

  test(
    'reads 30 days with today; missing data leaves the rest alone',
    () async {
      final health = FakeHealthDataService(
        daily: {
          HealthMetric.steps: {today: 4200, ago(29): 1, ago(30): 2},
        },
      );
      final c = await container(health);
      final recent = await c.read(recentHealthProvider.future);
      expect(recent!.valuesOf(HealthMetric.steps), {today: 4200, ago(29): 1});
      expect(recent.has(HealthMetric.sleep), isFalse);
      expect(recent.isEmpty, isFalse);
    },
  );

  test('the period follows the one picked in Trends', () async {
    final weekStart = ago(now.weekday - 1);
    final lastWeek = DateTime(
      weekStart.year,
      weekStart.month,
      weekStart.day - 3,
    );
    final health = FakeHealthDataService(
      daily: {
        HealthMetric.sleep: {weekStart: 400, lastWeek: 300},
      },
    );
    final c = await container(health);
    final sleep = periodHealthProvider(HealthMetric.sleep);
    expect((await c.read(sleep.future))?.data, {weekStart: 400});
    c.read(calorieOffsetProvider.notifier).state = 1;
    expect((await c.read(sleep.future))?.data, {lastWeek: 300});
  });

  test('refreshing picks up new values', () async {
    final health = FakeHealthDataService();
    final c = await container(health);
    expect((await c.read(recentHealthProvider.future))!.isEmpty, isTrue);
    health.daily = {
      HealthMetric.steps: {today: 12},
    };
    refreshHealth(c.invalidate);
    expect((await c.read(recentHealthProvider.future))!.isEmpty, isFalse);
  });

  test('deleting the account clears every stored choice', () {
    expect(ActivitySettingsStore.keys, [
      'activity_health_connected',
      'activity_health_access_version',
      'activity_health_offer_dismissed',
    ]);
  });
}
