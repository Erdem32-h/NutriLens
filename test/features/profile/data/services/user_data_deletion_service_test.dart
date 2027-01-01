import 'dart:io';

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/config/drift/app_database.dart';
import 'package:nutrilens/features/profile/data/services/user_data_deletion_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late AppDatabase db;
  late SharedPreferences prefs;
  late _RecordingRemoteUserDataStore remote;
  late UserDataDeletionService service;
  var cancelledReminders = 0;
  var cancelledRamadanNotifications = 0;
  var cancelledFastingNotifications = 0;

  setUp(() async {
    cancelledReminders = 0;
    cancelledRamadanNotifications = 0;
    cancelledFastingNotifications = 0;
    SharedPreferences.setMockInitialValues({
      'health_filters_allergens': ['milk'],
      'health_filters_diets': ['vegan'],
      'health_filters_oils': ['palm'],
      'health_filters_chemicals': ['msg'],
      'water_goal_glasses': 12,
      'water_reminder_enabled': true,
      'water_reminder_prompt_shown': true,
      'ramadan_enabled': true,
      'ramadan_sahur_offset_min': 30,
      'if_protocol': '18:6',
    });
    prefs = await SharedPreferences.getInstance();
    db = AppDatabase.forTesting(NativeDatabase.memory());
    remote = _RecordingRemoteUserDataStore();
    service = UserDataDeletionService(
      db: db,
      remoteStore: remote,
      preferences: prefs,
      cancelWaterReminders: () async => cancelledReminders++,
      cancelRamadanNotifications: () async => cancelledRamadanNotifications++,
      cancelFastingNotifications: () async => cancelledFastingNotifications++,
    );
  });

  tearDown(() async {
    await db.close();
  });

  test('deletes only user-scoped data and keeps product records', () async {
    await db
        .into(db.scanHistory)
        .insert(
          ScanHistoryCompanion.insert(
            id: 'scan-user-1',
            userId: 'user-1',
            barcode: '8691',
          ),
        );
    await db
        .into(db.scanHistory)
        .insert(
          ScanHistoryCompanion.insert(
            id: 'scan-user-2',
            userId: 'user-2',
            barcode: '8692',
          ),
        );
    await db
        .into(db.favorites)
        .insert(
          FavoritesCompanion.insert(
            id: 'fav-user-1',
            userId: 'user-1',
            barcode: '8691',
          ),
        );
    await db
        .into(db.blacklist)
        .insert(
          BlacklistCompanion.insert(
            id: 'block-user-1',
            userId: 'user-1',
            barcode: '8693',
          ),
        );
    await db
        .into(db.mealEntries)
        .insert(
          MealEntriesCompanion.insert(
            id: 'meal-user-1',
            userId: 'user-1',
            mealName: 'Kahvaltı',
            mealType: 'breakfast',
            capturedAt: DateTime(2026, 5, 10, 8),
          ),
        );
    await db
        .into(db.foodProducts)
        .insert(
          FoodProductsCompanion.insert(
            barcode: '8691',
            productName: const Value('Kullanıcı Eklediği Ürün'),
          ),
        );

    await service.deleteAllUserData('user-1');

    expect(await db.select(db.scanHistory).get(), hasLength(1));
    expect((await db.select(db.scanHistory).get()).single.userId, 'user-2');
    expect(await db.select(db.favorites).get(), isEmpty);
    expect(await db.select(db.blacklist).get(), isEmpty);
    expect(await db.select(db.mealEntries).get(), isEmpty);
    expect(await db.select(db.foodProducts).get(), hasLength(1));
    expect(prefs.getStringList('health_filters_allergens'), isNull);
  });

  test(
    'clears remote user tables without deleting community products',
    () async {
      await service.deleteAllUserData('user-1');

      expect(remote.deletedTables, [
        'scan_history:user_id:user-1',
        'favorites:user_id:user-1',
        'blacklist:user_id:user-1',
        'daily_scans:user_id:user-1',
        'meal_entries:user_id:user-1',
      ]);
      expect(remote.resetProfiles, ['user-1']);
      expect(
        remote.deletedTables.any(
          (entry) => entry.startsWith('community_products'),
        ),
        isFalse,
      );
    },
  );

  test('empties the user photo folder in cloud storage', () async {
    await service.deleteAllUserData('user-1');

    expect(remote.photoFolders, ['user-1']);
  });

  test(
    'resumed cleanup preserves another signed-in account preferences',
    () async {
      final cleaner = UserDataDeletionService(
        db: db,
        remoteStore: remote,
        preferences: prefs,
        currentUserId: () => 'user-2',
      );
      await cleaner.deleteLocalUserData('user-1');
      expect(prefs.getStringList('health_filters_allergens'), ['milk']);
      expect(prefs.getStringList('health_filters_diets'), ['vegan']);
    },
  );

  test('local cleanup clears health metrics without any remote call', () async {
    for (final id in ['user-1', 'user-2']) {
      await db
          .into(db.userMetrics)
          .insert(
            UserMetricsCompanion.insert(
              userId: id,
              sex: 'unspecified',
              birthYear: 1990,
              heightCm: 170,
              weightKg: 70,
              activityLevel: 'sedentary',
              updatedAt: DateTime(2026),
            ),
          );
    }
    await service.deleteLocalUserData('user-1');
    expect((await db.select(db.userMetrics).get()).single.userId, 'user-2');
    expect(remote.deletedTables, isEmpty);
    expect(remote.photoFolders, isEmpty);
    expect(remote.resetProfiles, isEmpty);
    expect(prefs.getStringList('health_filters_allergens'), isNull);
  });

  test('removes own thumbnail but preserves another user photo', () async {
    final dir = await Directory.systemTemp.createTemp('nutrilens-deletion-');
    addTearDown(() => dir.delete(recursive: true));
    final own = await File('${dir.path}/own.jpg').writeAsString('own');
    final shared = await File('${dir.path}/shared.jpg').writeAsString('shared');
    for (final item in [
      ('own', 'user-1', own.path),
      ('shared-1', 'user-1', shared.path),
      ('shared-2', 'user-2', shared.path),
    ]) {
      await db
          .into(db.mealEntries)
          .insert(
            MealEntriesCompanion.insert(
              id: item.$1,
              userId: item.$2,
              mealName: 'Meal',
              mealType: 'lunch',
              capturedAt: DateTime(2026),
              photoThumbnailPath: Value(item.$3),
            ),
          );
    }
    await service.deleteLocalUserData('user-1');
    expect(await own.exists(), isFalse);
    expect(await shared.exists(), isTrue);
    expect((await db.select(db.mealEntries).get()).single.userId, 'user-2');
    await service.deleteLocalUserData('user-1'); // Retry is safe.
  });

  test('a storage failure fails the whole deletion instead of passing', () async {
    // The user is told their data is gone; if the photos survived, that claim
    // is false. Better a visible error and a retry than a silent half-deletion.
    remote.failPhotoDeletion = true;

    await expectLater(service.deleteAllUserData('user-1'), throwsException);
  });

  test(
    'local cleanup removes water logs, prefs and pending reminders',
    () async {
      for (final id in ['user-1', 'user-2']) {
        await db
            .into(db.waterLogs)
            .insert(
              WaterLogsCompanion.insert(
                userId: id,
                day: '2026-09-13',
                goalGlasses: 10,
              ),
            );
      }
      await service.deleteLocalUserData('user-1');
      expect((await db.select(db.waterLogs).get()).single.userId, 'user-2');
      expect(prefs.getInt('water_goal_glasses'), isNull);
      expect(prefs.getBool('water_reminder_enabled'), isNull);
      expect(prefs.getBool('water_reminder_prompt_shown'), isNull);
      expect(cancelledReminders, 1);
    },
  );

  test(
    'resumed deletion of another account keeps current user reminders',
    () async {
      final other = UserDataDeletionService(
        db: db,
        remoteStore: remote,
        preferences: prefs,
        currentUserId: () => 'user-2',
        cancelWaterReminders: () async => cancelledReminders++,
      );
      await other.deleteLocalUserData('user-1');
      expect(cancelledReminders, 0);
      expect(prefs.getBool('water_reminder_enabled'), isTrue);
    },
  );

  test('a throwing notification plugin does not fail local cleanup', () async {
    final flaky = UserDataDeletionService(
      db: db,
      remoteStore: remote,
      preferences: prefs,
      cancelWaterReminders: () async => throw StateError('no plugin'),
    );
    await db
        .into(db.waterLogs)
        .insert(
          WaterLogsCompanion.insert(
            userId: 'user-1',
            day: '2026-09-13',
            goalGlasses: 10,
          ),
        );

    await flaky.deleteLocalUserData('user-1');

    expect(await db.select(db.waterLogs).get(), isEmpty);
    expect(prefs.getBool('water_reminder_enabled'), isNull);
  });

  test(
    'local cleanup removes fasting days, Ramadan prefs and pending notifications',
    () async {
      for (final id in ['user-1', 'user-2']) {
        await db
            .into(db.fastingDays)
            .insert(FastingDaysCompanion.insert(userId: id, day: '2027-02-19'));
      }
      await service.deleteLocalUserData('user-1');
      expect((await db.select(db.fastingDays).get()).single.userId, 'user-2');
      expect(prefs.getBool('ramadan_enabled'), isNull);
      expect(prefs.getInt('ramadan_sahur_offset_min'), isNull);
      expect(cancelledRamadanNotifications, 1);
    },
  );

  test(
    'local cleanup removes fasting sessions and the protocol preference',
    () async {
      for (final id in ['user-1', 'user-2']) {
        await db
            .into(db.fastingSessions)
            .insert(
              FastingSessionsCompanion.insert(
                id: 'session-$id',
                userId: id,
                startedAt: DateTime(2027, 2, 19, 20),
                targetMinutes: 16 * 60,
              ),
            );
      }
      await service.deleteLocalUserData('user-1');
      expect(
        (await db.select(db.fastingSessions).get()).single.userId,
        'user-2',
      );
      expect(prefs.getString('if_protocol'), isNull);
      expect(cancelledFastingNotifications, 1);
    },
  );

  test(
    'a throwing fasting notification plugin does not fail local cleanup',
    () async {
      final flaky = UserDataDeletionService(
        db: db,
        remoteStore: remote,
        preferences: prefs,
        cancelFastingNotifications: () async => throw StateError('no plugin'),
      );
      await db
          .into(db.fastingSessions)
          .insert(
            FastingSessionsCompanion.insert(
              id: 'session-user-1',
              userId: 'user-1',
              startedAt: DateTime(2027, 2, 19, 20),
              targetMinutes: 16 * 60,
            ),
          );

      await flaky.deleteLocalUserData('user-1');

      expect(await db.select(db.fastingSessions).get(), isEmpty);
      expect(prefs.getString('if_protocol'), isNull);
    },
  );

  test(
    'a throwing Ramadan notification plugin does not fail local cleanup',
    () async {
      final flaky = UserDataDeletionService(
        db: db,
        remoteStore: remote,
        preferences: prefs,
        cancelRamadanNotifications: () async => throw StateError('no plugin'),
      );
      await db
          .into(db.fastingDays)
          .insert(
            FastingDaysCompanion.insert(userId: 'user-1', day: '2027-02-19'),
          );

      await flaky.deleteLocalUserData('user-1');

      expect(await db.select(db.fastingDays).get(), isEmpty);
      expect(prefs.getBool('ramadan_enabled'), isNull);
    },
  );

  group('SupabaseRemoteUserDataStore.clearedProfileColumns', () {
    // Compliance test: the body measurements are declared as health data in
    // both store privacy forms, so a deletion request has to reach them.
    const bodyColumns = [
      'sex',
      'birth_year',
      'height_cm',
      'weight_kg',
      'target_weight_kg',
      'activity_level',
    ];

    for (final column in bodyColumns) {
      test('clears $column', () {
        expect(
          SupabaseRemoteUserDataStore.clearedProfileColumns,
          containsPair(column, isNull),
        );
      });
    }

    test('clears preferences jsonb', () {
      expect(
        SupabaseRemoteUserDataStore.clearedProfileColumns['preferences'],
        isEmpty,
      );
    });
  });

  test(
    'yeni aktivite, uyarlama, esik ve bildirim anahtarlarini temizler',
    () async {
      var retentionCancelled = 0;
      await prefs.setBool('activity_health_connected', true);
      await prefs.setInt('adaptive_calorie_target_kcal', 1850);
      await prefs.setBool('health_safety_has_condition', true);
      await prefs.setStringList('personal_priorities', ['lowSugar']);
      await prefs.setString('personal_thresholds', '{"max_sugar":10}');
      await prefs.setStringList('dismissed_counterfeit_alerts', ['869::cf1']);

      final cleaner = UserDataDeletionService(
        db: db,
        remoteStore: remote,
        preferences: prefs,
        cancelRetentionNotifications: () async => retentionCancelled++,
      );

      await cleaner.deleteAllUserData('user-1');

      expect(prefs.getBool('activity_health_connected'), isNull);
      expect(prefs.getInt('adaptive_calorie_target_kcal'), isNull);
      expect(prefs.getBool('health_safety_has_condition'), isNull);
      expect(prefs.getStringList('personal_priorities'), isNull);
      expect(prefs.getString('personal_thresholds'), isNull);
      expect(prefs.getStringList('dismissed_counterfeit_alerts'), isNull);
      expect(retentionCancelled, 1);
    },
  );

  test('kilo gecmisini, ayarini ve hatirlatmalarini siler', () async {
    var cancelled = 0;
    await prefs.setBool('weight_reminder_enabled', true);
    for (final id in ['user-1', 'user-2']) {
      await db
          .into(db.weightEntries)
          .insert(
            WeightEntriesCompanion.insert(
              userId: id,
              day: '2026-12-01',
              weightKg: 80,
            ),
          );
    }
    final cleaner = UserDataDeletionService(
      db: db,
      remoteStore: remote,
      preferences: prefs,
      cancelWeightReminders: () async => cancelled++,
    );

    await cleaner.deleteAllUserData('user-1');

    expect((await db.select(db.weightEntries).get()).single.userId, 'user-2');
    expect(prefs.getBool('weight_reminder_enabled'), isNull);
    expect(cancelled, 1);
  });

  test('nefes kaydini, ayarlarini ve hatirlatmalarini siler', () async {
    var cancelled = 0;
    await prefs.setBool('breathing_reminder_enabled', true);
    await prefs.setBool('breathing_safety_seen', true);
    for (final id in ['user-1', 'user-2']) {
      await db
          .into(db.breathingLogs)
          .insert(
            BreathingLogsCompanion.insert(
              userId: id,
              day: '2027-01-01',
              sets: 2,
            ),
          );
    }
    final cleaner = UserDataDeletionService(
      db: db,
      remoteStore: remote,
      preferences: prefs,
      cancelBreathingReminders: () async => cancelled++,
    );

    await cleaner.deleteAllUserData('user-1');

    expect((await db.select(db.breathingLogs).get()).single.userId, 'user-2');
    expect(prefs.getBool('breathing_reminder_enabled'), isNull);
    expect(prefs.getBool('breathing_safety_seen'), isNull);
    expect(cancelled, 1);
  });
}

class _RecordingRemoteUserDataStore implements RemoteUserDataStore {
  final deletedTables = <String>[];
  final resetProfiles = <String>[];
  final photoFolders = <String>[];
  bool failPhotoDeletion = false;

  @override
  Future<void> deleteRows({
    required String table,
    required String userIdColumn,
    required String userId,
  }) async {
    deletedTables.add('$table:$userIdColumn:$userId');
  }

  @override
  Future<void> resetUserProfile(String userId) async {
    resetProfiles.add(userId);
  }

  @override
  Future<void> deleteMealPhotos(String userId) async {
    if (failPhotoDeletion) throw Exception('storage unavailable');
    photoFolders.add(userId);
  }
}
