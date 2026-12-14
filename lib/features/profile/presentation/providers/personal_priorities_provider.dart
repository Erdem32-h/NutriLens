import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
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

const personalPreferenceKeys = <String>[
  _prefsKey,
  _thresholdsKey,
  _prefsUpdatedAtKey,
];

void _pushPreferencesToCloud(Ref ref) {
  if (!SupabaseConfig.isInitialized) return;
  try {
    final client = Supabase.instance.client;
    final userId = client.auth.currentUser?.id;
    if (userId == null) return;
    final priorities = ref.read(personalPrioritiesProvider);
    final thresholds = ref.read(personalThresholdsProvider);
    final now = DateTime.now().toUtc();
    ref
        .read(sharedPreferencesProvider)
        .setString(_prefsUpdatedAtKey, now.toIso8601String());
    unawaited(
      PersonalPreferencesRemoteDataSource(client).upsert(
        userId: userId,
        priorities: priorities,
        thresholds: thresholds,
        updatedAt: now,
      ),
    );
  } catch (_) {}
}

/// The nutrition priorities the user opted into, stored on the device by
/// enum name. Unknown names (a criterion removed in a later version) are
/// dropped on read.
class PersonalPrioritiesNotifier extends Notifier<Set<FitCriterion>> {
  @override
  Set<FitCriterion> build() {
    final saved = ref.watch(sharedPreferencesProvider).getStringList(_prefsKey);
    if (saved == null) return const {};
    final byName = FitCriterion.values.asNameMap();
    return Set.unmodifiable(saved.map((n) => byName[n]).nonNulls);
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
    final raw = ref.watch(sharedPreferencesProvider).getString(_thresholdsKey);
    if (raw == null || raw.isEmpty) return const PersonalThresholds();
    try {
      final map = jsonDecode(raw);
      if (map is Map<String, dynamic>) {
        return PersonalThresholds.fromJson(map);
      }
    } catch (_) {}
    return const PersonalThresholds();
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

/// Oturum açıldığında cihaz dışı kaydedilmiş öncelik & eşikleri tek seferlik
/// çeker (uzak veri yerelden yeniyse veya yerel boşsa).
final personalPreferencesSyncProvider = Provider<void>((ref) {
  if (!SupabaseConfig.isInitialized) return;
  final userId = ref.watch(currentUserProvider)?.id;
  if (userId == null) return;
  Future(() async {
    try {
      final client = Supabase.instance.client;
      final remote = await PersonalPreferencesRemoteDataSource(
        client,
      ).fetch(userId);
      if (remote == null || remote.isEmpty) return;

      final prefs = ref.read(sharedPreferencesProvider);
      final localUpdated = DateTime.tryParse(
        prefs.getString(_prefsUpdatedAtKey) ?? '',
      );
      final localEmpty =
          (prefs.getStringList(_prefsKey) ?? const []).isEmpty &&
          (prefs.getString(_thresholdsKey) ?? '').isEmpty;

      final remoteIsNewer =
          remote.updatedAt != null &&
          (localUpdated == null || remote.updatedAt!.isAfter(localUpdated));
      if (!localEmpty && !remoteIsNewer) return;

      await prefs.setStringList(_prefsKey, [
        for (final c in remote.priorities) c.name,
      ]);
      if (remote.thresholds.isEmpty) {
        await prefs.remove(_thresholdsKey);
      } else {
        await prefs.setString(
          _thresholdsKey,
          jsonEncode(remote.thresholds.toJson()),
        );
      }
      if (remote.updatedAt != null) {
        await prefs.setString(
          _prefsUpdatedAtKey,
          remote.updatedAt!.toIso8601String(),
        );
      }
      ref.invalidate(personalPrioritiesProvider);
      ref.invalidate(personalThresholdsProvider);
    } catch (_) {}
  });
});
