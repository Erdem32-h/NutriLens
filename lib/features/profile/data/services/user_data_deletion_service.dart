import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../config/drift/app_database.dart';
import '../../../../core/services/health_safety_store.dart';
import '../../../activity/data/activity_settings_store.dart';
import '../../../breathing/data/breathing_settings_store.dart';
import '../../../counterfeit/data/services/past_scan_counterfeit_checker.dart';
import '../../../fasting/data/fasting_settings_store.dart';
import '../../../meals/data/datasources/meal_remote_datasource.dart';
import '../../../ramadan/data/ramadan_settings_store.dart';
import '../../../water/data/water_settings_store.dart';
import '../../../weight/data/weight_settings_store.dart';
import '../../presentation/providers/personal_priorities_provider.dart';
import '../adaptive_calorie_store.dart';
import 'account_deletion_service.dart';
import 'storage_folder_cleaner.dart';

abstract interface class RemoteUserDataStore {
  Future<void> deleteRows({
    required String table,
    required String userIdColumn,
    required String userId,
  });

  Future<void> resetUserProfile(String userId);

  /// Empty the user's folder in the meal-photo bucket.
  ///
  /// Storage objects are not rows: deleting the auth user cascades through
  /// every table but leaves uploaded files untouched, so this has to be an
  /// explicit step in both the "delete my data" and "delete my account" paths.
  Future<void> deleteMealPhotos(String userId);
}

class SupabaseRemoteUserDataStore implements RemoteUserDataStore {
  final SupabaseClient _client;

  const SupabaseRemoteUserDataStore(this._client);

  /// Everything [resetUserProfile] wipes, minus the `updated_at` stamp.
  ///
  /// Exposed as data so a test can assert the body-measurement columns are in
  /// here. They arrived with the personal calorie target and were missed by the
  /// first version of this reset, which meant "delete all my data" left the
  /// user's height, weight and birth year on the server.
  static const clearedProfileColumns = <String, Object?>{
    'selected_allergens': <String>[],
    'diet_vegan': false,
    'diet_vegetarian': false,
    'diet_gluten_free': false,
    'diet_halal': false,
    'filter_palm_oil': false,
    'filter_canola_oil': false,
    'filter_cotton_oil': false,
    'filter_soy_oil': false,
    'filter_aspartame': false,
    'filter_msg': false,
    'filter_corn_syrup': false,
    // Body measurements behind the personal calorie target. Health data — the
    // App Store and Play declarations both name it, so deletion must reach it.
    'sex': null,
    'birth_year': null,
    'height_cm': null,
    'weight_kg': null,
    'target_weight_kg': null,
    'activity_level': null,
    'preferences': <String, Object?>{},
  };

  @override
  Future<void> deleteRows({
    required String table,
    required String userIdColumn,
    required String userId,
  }) async {
    await _client.from(table).delete().eq(userIdColumn, userId);
  }

  @override
  Future<void> resetUserProfile(String userId) async {
    await _client
        .from('user_profiles')
        .update({
          ...clearedProfileColumns,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', userId);
  }

  @override
  Future<void> deleteMealPhotos(String userId) async {
    final bucket = _client.storage.from(MealRemoteDataSource.bucket);
    await StorageFolderCleaner(
      list: (path) async {
        final objects = await bucket.list(
          path: path,
          searchOptions: const SearchOptions(limit: 100),
        );
        return [
          for (final object in objects)
            StorageCleanupEntry(object.name, isFolder: object.id == null),
        ];
      },
      remove: (paths) async {
        await bucket.remove(paths);
      },
    ).clean(userId);
  }
}

class UserDataDeletionService implements UserDataCleaner {
  static const _healthFilterKeys = [
    'health_filters_allergens',
    'health_filters_diets',
    'health_filters_oils',
    'health_filters_chemicals',
  ];

  final AppDatabase _db;
  final RemoteUserDataStore _remoteStore;
  final SharedPreferences _preferences;
  final String? Function()? _currentUserId;
  final Future<void> Function()? _cancelWaterReminders;
  final Future<void> Function()? _cancelRamadanNotifications;
  final Future<void> Function()? _cancelFastingNotifications;
  final Future<void> Function()? _cancelWeightReminders;
  final Future<void> Function()? _cancelBreathingReminders;
  final Future<void> Function()? _cancelRetentionNotifications;

  const UserDataDeletionService({
    required AppDatabase db,
    required RemoteUserDataStore remoteStore,
    required SharedPreferences preferences,
    String? Function()? currentUserId,
    Future<void> Function()? cancelWaterReminders,
    Future<void> Function()? cancelRamadanNotifications,
    Future<void> Function()? cancelFastingNotifications,
    Future<void> Function()? cancelWeightReminders,
    Future<void> Function()? cancelBreathingReminders,
    Future<void> Function()? cancelRetentionNotifications,
  }) : _db = db,
       _remoteStore = remoteStore,
       _preferences = preferences,
       _currentUserId = currentUserId,
       _cancelWaterReminders = cancelWaterReminders,
       _cancelRamadanNotifications = cancelRamadanNotifications,
       _cancelFastingNotifications = cancelFastingNotifications,
       _cancelWeightReminders = cancelWeightReminders,
       _cancelBreathingReminders = cancelBreathingReminders,
       _cancelRetentionNotifications = cancelRetentionNotifications;

  @override
  Future<void> deleteAllUserData(String userId) async {
    await _deleteRemoteUserData(userId);
    await deleteLocalUserData(userId);
  }

  Future<void> _deleteRemoteUserData(String userId) async {
    await _remoteStore.deleteRows(
      table: 'scan_history',
      userIdColumn: 'user_id',
      userId: userId,
    );
    await _remoteStore.deleteRows(
      table: 'favorites',
      userIdColumn: 'user_id',
      userId: userId,
    );
    await _remoteStore.deleteRows(
      table: 'blacklist',
      userIdColumn: 'user_id',
      userId: userId,
    );
    await _remoteStore.deleteRows(
      table: 'daily_scans',
      userIdColumn: 'user_id',
      userId: userId,
    );
    // Cloud meals are premium-only, but the row survives losing premium — so
    // this runs for everyone, not just current subscribers.
    await _remoteStore.deleteRows(
      table: 'meal_entries',
      userIdColumn: 'user_id',
      userId: userId,
    );
    await _remoteStore.resetUserProfile(userId);
    // Last, and allowed to throw: a failure here surfaces as "deletion failed"
    // and the user retries. Every step above is idempotent, so a retry is safe.
    // Swallowing it would leave photos on the server while telling the user
    // their data is gone.
    await _remoteStore.deleteMealPhotos(userId);
  }

  @override
  Future<void> deleteLocalUserData(String userId) async {
    final meals = await (_db.select(
      _db.mealEntries,
    )..where((table) => table.userId.equals(userId))).get();
    // Remove files before their rows so a failed delete remains retryable.
    // Never delete a thumbnail still referenced by another user's meal.
    for (final meal in meals) {
      final path = meal.photoThumbnailPath;
      if (path == null) continue;
      final otherOwners =
          await (_db.select(_db.mealEntries)..where(
                (table) =>
                    table.photoThumbnailPath.equals(path) &
                    table.userId.equals(userId).not(),
              ))
              .get();
      if (otherOwners.isNotEmpty) continue;
      final file = File(path);
      if (await file.exists()) await file.delete();
    }
    await _db.transaction(() async {
      await (_db.delete(
        _db.scanHistory,
      )..where((table) => table.userId.equals(userId))).go();
      await (_db.delete(
        _db.favorites,
      )..where((table) => table.userId.equals(userId))).go();
      await (_db.delete(
        _db.blacklist,
      )..where((table) => table.userId.equals(userId))).go();
      await (_db.delete(
        _db.mealEntries,
      )..where((table) => table.userId.equals(userId))).go();
      await (_db.delete(
        _db.userMetrics,
      )..where((table) => table.userId.equals(userId))).go();
      await (_db.delete(
        _db.weightEntries,
      )..where((table) => table.userId.equals(userId))).go();
      await (_db.delete(
        _db.waterLogs,
      )..where((table) => table.userId.equals(userId))).go();
      await (_db.delete(
        _db.breathingLogs,
      )..where((table) => table.userId.equals(userId))).go();
      await (_db.delete(
        _db.fastingDays,
      )..where((table) => table.userId.equals(userId))).go();
      await (_db.delete(
        _db.fastingSessions,
      )..where((table) => table.userId.equals(userId))).go();
    });
    // Preferences are device-global, unlike rows. A resumed deletion of A
    // must not clear health filters now belonging to signed-in user B.
    final currentId = _currentUserId?.call();
    if (currentId == null || currentId == userId) {
      await _clearLocalProfilePreferences();
      // Best-effort: a missing/throwing notification plugin must not fail
      // deletion — that would leave the pending-cleanup marker set forever,
      // with every resume re-hitting the same throwing call (rows and
      // preferences are already gone by this point, so retrying buys nothing).
      try {
        await _cancelWaterReminders?.call();
      } catch (e) {
        debugPrint('[UserDataDeletion] water reminder cancel failed: $e');
      }
      try {
        await _cancelRamadanNotifications?.call();
      } catch (e) {
        debugPrint('[UserDataDeletion] ramadan notification cancel failed: $e');
      }
      try {
        await _cancelFastingNotifications?.call();
      } catch (e) {
        debugPrint('[UserDataDeletion] fasting notification cancel failed: $e');
      }
      try {
        await _cancelWeightReminders?.call();
      } catch (e) {
        debugPrint('[UserDataDeletion] weight reminder cancel failed: $e');
      }
      try {
        await _cancelBreathingReminders?.call();
      } catch (e) {
        debugPrint('[UserDataDeletion] breathing reminder cancel failed: $e');
      }
      try {
        await _cancelRetentionNotifications?.call();
      } catch (e) {
        debugPrint(
          '[UserDataDeletion] retention notification cancel failed: $e',
        );
      }
    }
  }

  Future<void> _clearLocalProfilePreferences() async {
    for (final key in [
      ..._healthFilterKeys,
      ...WaterSettingsStore.keys,
      ...RamadanSettingsStore.keys,
      ...FastingSettingsStore.keys,
      ...WeightSettingsStore.keys,
      ...BreathingSettingsStore.keys,
      ...ActivitySettingsStore.keys,
      ...AdaptiveCalorieStore.keys,
      ...HealthSafetyStore.keys,
      ...personalPreferenceKeys,
      ...PastScanCounterfeitChecker.keys,
    ]) {
      await _preferences.remove(key);
    }
  }
}
