import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/providers/locale_provider.dart';
import '../../../../core/services/personal_fit_calculator.dart';
import '../../domain/family_member_profile.dart';

const String _kFamilyProfilesKey = 'family_profiles_v1';

/// On-device adult family profiles stored synchronously from SharedPreferences
/// (avoids first-frame empty state, matching `HealthFiltersNotifier`).
class FamilyProfilesNotifier extends Notifier<List<FamilyMemberProfile>> {
  @override
  List<FamilyMemberProfile> build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return _read(prefs);
  }

  static List<FamilyMemberProfile> _read(SharedPreferences prefs) {
    final raw = prefs.getString(_kFamilyProfilesKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .whereType<Map<String, dynamic>>()
          .map(FamilyMemberProfile.fromJson)
          .where((m) => m.id.isNotEmpty && m.name.isNotEmpty)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> _save(List<FamilyMemberProfile> next) async {
    state = next;
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString(
      _kFamilyProfilesKey,
      jsonEncode(next.map((m) => m.toJson()).toList()),
    );
  }

  Future<void> addMember({
    required String name,
    List<String> allergens = const [],
    List<String> diets = const [],
    Set<FitCriterion> priorities = const {},
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final member = FamilyMemberProfile(
      id: 'fam_${DateTime.now().microsecondsSinceEpoch}',
      name: trimmed,
      allergens: allergens,
      diets: diets,
      priorities: priorities,
    );
    await _save([...state, member]);
  }

  Future<void> removeMember(String id) async {
    await _save(state.where((m) => m.id != id).toList());
  }
}

final familyProfilesProvider =
    NotifierProvider<FamilyProfilesNotifier, List<FamilyMemberProfile>>(
      FamilyProfilesNotifier.new,
    );
