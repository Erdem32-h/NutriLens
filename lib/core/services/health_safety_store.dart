import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../providers/locale_provider.dart' show sharedPreferencesProvider;

/// Below this age the app never suggests eating less or fasting.
const int kAdultAge = 18;

/// True when the app must not suggest a calorie deficit or a fast: the user
/// said one of the listed conditions applies, or is a minor.
bool isHealthRestricted({required bool? hasCondition, required int? age}) =>
    hasCondition == true || (age != null && age < kAdultAge);

/// The answer to "does any of these apply to you?" (pregnancy, breastfeeding,
/// diabetes, regular medication, eating disorder, under 18).
///
/// Only yes/no is kept, never which condition, and it must stay out of the
/// cloud mirror and analytics. Null means not asked yet.
class HealthSafetyStore {
  static const _key = 'health_safety_has_condition';

  static const keys = [_key];

  final SharedPreferences _prefs;

  const HealthSafetyStore(this._prefs);

  bool? get hasCondition => _prefs.getBool(_key);

  Future<void> setHasCondition(bool value) => _prefs.setBool(_key, value);

  Future<void> clear() => _prefs.remove(_key);
}

final healthSafetyStoreProvider = Provider<HealthSafetyStore?>((ref) {
  try {
    return HealthSafetyStore(ref.watch(sharedPreferencesProvider));
  } catch (_) {
    return null;
  }
});

class HealthSafetyNotifier extends Notifier<bool?> {
  @override
  bool? build() => ref.watch(healthSafetyStoreProvider)?.hasCondition;

  Future<void> answer(bool hasCondition) async {
    await ref.read(healthSafetyStoreProvider)?.setHasCondition(hasCondition);
    state = hasCondition;
  }

  Future<void> clear() async {
    await ref.read(healthSafetyStoreProvider)?.clear();
    state = null;
  }
}

final healthSafetyProvider = NotifierProvider<HealthSafetyNotifier, bool?>(
  HealthSafetyNotifier.new,
);
