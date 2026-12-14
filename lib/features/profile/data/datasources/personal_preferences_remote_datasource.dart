import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/services/personal_fit_calculator.dart';
import '../../domain/personal_thresholds.dart';

class PersonalPreferencesSnapshot {
  final Set<FitCriterion> priorities;
  final PersonalThresholds thresholds;
  final DateTime? updatedAt;

  const PersonalPreferencesSnapshot({
    required this.priorities,
    required this.thresholds,
    this.updatedAt,
  });

  bool get isEmpty => priorities.isEmpty && thresholds.isEmpty;
}

/// `user_profiles.preferences` JSONB alanı üzerinden öncelikler + özel eşikler
/// için best-effort bulut senkronizasyonu. Çevrimdışı veya eski şemada sessizce
/// yoksayılır; cihaz içi SharedPreferences kaynak olmaya devam eder.
class PersonalPreferencesRemoteDataSource {
  final SupabaseClient _client;

  const PersonalPreferencesRemoteDataSource(this._client);

  Future<PersonalPreferencesSnapshot?> fetch(String userId) async {
    try {
      final row = await _client
          .from('user_profiles')
          .select('preferences')
          .eq('id', userId)
          .maybeSingle();
      final prefs = row?['preferences'];
      if (prefs is! Map<String, dynamic> || prefs.isEmpty) return null;

      final byName = FitCriterion.values.asNameMap();
      final rawPriorities = prefs['priorities'];
      final priorities = <FitCriterion>{};
      if (rawPriorities is List) {
        for (final item in rawPriorities) {
          if (item is String && byName.containsKey(item)) {
            priorities.add(byName[item]!);
          }
        }
      }

      final rawThresholds = prefs['thresholds'];
      final thresholds = rawThresholds is Map<String, dynamic>
          ? PersonalThresholds.fromJson(rawThresholds)
          : const PersonalThresholds();

      final updatedAt = DateTime.tryParse(
        prefs['updated_at'] as String? ?? '',
      );

      return PersonalPreferencesSnapshot(
        priorities: Set.unmodifiable(priorities),
        thresholds: thresholds,
        updatedAt: updatedAt,
      );
    } catch (e) {
      debugPrint('[PersonalPrefsRemote] fetch failed: $e');
      return null;
    }
  }

  Future<void> upsert({
    required String userId,
    required Set<FitCriterion> priorities,
    required PersonalThresholds thresholds,
    required DateTime updatedAt,
  }) async {
    try {
      await _client
          .from('user_profiles')
          .update({
            'preferences': {
              'priorities': [for (final c in priorities) c.name],
              'thresholds': thresholds.toJson(),
              'updated_at': updatedAt.toUtc().toIso8601String(),
            },
          })
          .eq('id', userId);
    } catch (e) {
      debugPrint('[PersonalPrefsRemote] upsert failed: $e');
    }
  }
}
