import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../config/supabase/supabase_config.dart';
import '../../../../core/providers/locale_provider.dart'
    show sharedPreferencesProvider;
import '../../../../core/services/personal_fit_calculator.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/datasources/personal_preferences_remote_datasource.dart';
import '../../domain/personal_thresholds.dart';

const _prefsKey = 'personal_priorities';
const _thresholdsKey = 'personal_thresholds';
const _prefsUpdatedAtKey = 'personal_preferences_updated_at';

/// Account the device copy was last synced with; absent for guest data.
const _prefsOwnerKey = 'personal_preferences_owner';

const personalPreferenceKeys = <String>[
  _prefsKey,
  _thresholdsKey,
  _prefsUpdatedAtKey,
  _prefsOwnerKey,
];

({Set<FitCriterion> priorities, PersonalThresholds thresholds}) _readLocal(
  SharedPreferences prefs,
) {
  final byName = FitCriterion.values.asNameMap();
  final saved = prefs.getStringList(_prefsKey) ?? const <String>[];
  var thresholds = const PersonalThresholds();
  try {
    final map = jsonDecode(prefs.getString(_thresholdsKey) ?? '{}');
    if (map is Map<String, dynamic>) {
      thresholds = PersonalThresholds.fromJson(map);
    }
  } catch (e) {
    debugPrint('[PersonalPrefs] stored thresholds unreadable: $e');
  }
  return (
    priorities: Set.unmodifiable(saved.map((n) => byName[n]).nonNulls),
    thresholds: thresholds,
  );
}

void _pushPreferencesToCloud(Ref ref) {
  final now = DateTime.now().toUtc();
  // Stamped before any early return: offline and guest edits must also win
  // over an older cloud copy.
  final prefs = ref.read(sharedPreferencesProvider);
  prefs.setString(_prefsUpdatedAtKey, now.toIso8601String());
  if (!SupabaseConfig.isInitialized) return;
  try {
    final client = Supabase.instance.client;
    final userId = client.auth.currentUser?.id;
    if (userId == null) return;
    prefs.setString(_prefsOwnerKey, userId);
    final priorities = ref.read(personalPrioritiesProvider);
    final thresholds = ref.read(personalThresholdsProvider);
    unawaited(
      PersonalPreferencesRemoteDataSource(client).upsert(
        userId: userId,
        priorities: priorities,
        thresholds: thresholds,
        updatedAt: now,
      ),
    );
  } catch (e) {
    debugPrint('[PersonalPrefs] push failed: $e');
  }
}

/// The nutrition priorities the user opted into, stored on the device by
/// enum name. Unknown names (a criterion removed in a later version) are
/// dropped on read.
class PersonalPrioritiesNotifier extends Notifier<Set<FitCriterion>> {
  @override
  Set<FitCriterion> build() {
    return _readLocal(ref.watch(sharedPreferencesProvider)).priorities;
  }

  void toggle(FitCriterion criterion) {
    final next = state.contains(criterion)
        ? state.difference({criterion})
        : state.union({criterion});
    state = Set.unmodifiable(next);
    ref.read(sharedPreferencesProvider).setStringList(_prefsKey, [
      for (final c in next) c.name,
    ]);
    _pushPreferencesToCloud(ref);
  }
}

final personalPrioritiesProvider =
    NotifierProvider<PersonalPrioritiesNotifier, Set<FitCriterion>>(
      PersonalPrioritiesNotifier.new,
    );

class PersonalThresholdsNotifier extends Notifier<PersonalThresholds> {
  @override
  PersonalThresholds build() {
    return _readLocal(ref.watch(sharedPreferencesProvider)).thresholds;
  }

  Future<void> update(PersonalThresholds next) async {
    state = next;
    final prefs = ref.read(sharedPreferencesProvider);
    if (next.isEmpty) {
      await prefs.remove(_thresholdsKey);
    } else {
      await prefs.setString(_thresholdsKey, jsonEncode(next.toJson()));
    }
    _pushPreferencesToCloud(ref);
  }

  Future<void> reset() => update(const PersonalThresholds());
}

final personalThresholdsProvider =
    NotifierProvider<PersonalThresholdsNotifier, PersonalThresholds>(
      PersonalThresholdsNotifier.new,
    );

/// Cihazdaki öncelik & eşikleri [userId] hesabının bulut kopyasıyla eşitler;
/// yeni olan kazanır, boşaltılmış liste de geçerli bir değişikliktir. Yerel
/// veri değiştiyse true döner. Bulut okunamazsa hata fırlatır.
Future<bool> syncPersonalPreferences({
  required SharedPreferences prefs,
  required PersonalPreferencesRemoteDataSource remote,
  required String userId,
}) async {
  var changed = false;
  final owner = prefs.getString(_prefsOwnerKey);
  if (owner != null && owner != userId) {
    // Önceki hesabın tercihleri bu hesaba karışmasın.
    for (final key in personalPreferenceKeys) {
      await prefs.remove(key);
    }
    changed = true;
  }

  final cloud = await remote.fetch(userId);
  final localUpdated = DateTime.tryParse(
    prefs.getString(_prefsUpdatedAtKey) ?? '',
  );
  final local = _readLocal(prefs);
  final cloudUpdated = cloud?.updatedAt;

  if (cloud != null &&
      cloudUpdated != null &&
      (localUpdated == null || cloudUpdated.isAfter(localUpdated))) {
    await prefs.setStringList(_prefsKey, [
      for (final c in cloud.priorities) c.name,
    ]);
    if (cloud.thresholds.isEmpty) {
      await prefs.remove(_thresholdsKey);
    } else {
      await prefs.setString(
        _thresholdsKey,
        jsonEncode(cloud.thresholds.toJson()),
      );
    }
    await prefs.setString(_prefsUpdatedAtKey, cloudUpdated.toIso8601String());
    changed = true;
  } else if (localUpdated != null
      ? cloudUpdated == null || localUpdated.isAfter(cloudUpdated)
      : local.priorities.isNotEmpty || !local.thresholds.isEmpty) {
    // Çevrimdışı/misafir değişiklik ya da senkrondan önceki sürümün verisi.
    final stamp = localUpdated ?? DateTime.now().toUtc();
    await prefs.setString(_prefsUpdatedAtKey, stamp.toIso8601String());
    await remote.upsert(
      userId: userId,
      priorities: local.priorities,
      thresholds: local.thresholds,
      updatedAt: stamp,
    );
  }
  await prefs.setString(_prefsOwnerKey, userId);
  return changed;
}

/// Oturum açıldığında [syncPersonalPreferences]'ı bir kez çalıştırır.
final personalPreferencesSyncProvider = Provider<void>((ref) {
  if (!SupabaseConfig.isInitialized) return;
  final userId = ref.watch(currentUserProvider)?.id;
  if (userId == null) return;
  Future(() async {
    try {
      await syncPersonalPreferences(
        prefs: ref.read(sharedPreferencesProvider),
        remote: PersonalPreferencesRemoteDataSource(Supabase.instance.client),
        userId: userId,
      );
    } catch (e) {
      debugPrint('[PersonalPrefs] sync failed: $e');
    }
    // Hata olsa bile: önceki hesabın verisi bu noktada silinmiş olabilir.
    if (!ref.mounted) return;
    ref.invalidate(personalPrioritiesProvider);
    ref.invalidate(personalThresholdsProvider);
  });
});
