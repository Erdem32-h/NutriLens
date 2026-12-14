import 'package:shared_preferences/shared_preferences.dart';

/// Uyarlanan günlük kalori hedefini ve 14 günlük bekleme süresini saklar.
class AdaptiveCalorieStore {
  static const _targetKey = 'adaptive_calorie_target_kcal';
  static const _appliedAtKey = 'adaptive_calorie_applied_at';
  static const _dismissedAtKey = 'adaptive_calorie_dismissed_at';

  static const keys = <String>[_targetKey, _appliedAtKey, _dismissedAtKey];
  static const Duration cooldown = Duration(days: 14);

  final SharedPreferences _prefs;

  const AdaptiveCalorieStore(this._prefs);

  int? get adaptedTargetKcal => _prefs.getInt(_targetKey);

  bool isInCooldown(DateTime now) {
    final last = _latestDate(_appliedAtKey, _dismissedAtKey);
    if (last == null) return false;
    return now.difference(last) < cooldown;
  }

  Future<void> apply(int kcal, DateTime now) async {
    await _prefs.setInt(_targetKey, kcal);
    await _prefs.setString(_appliedAtKey, now.toIso8601String());
  }

  Future<void> dismiss(DateTime now) async {
    await _prefs.setString(_dismissedAtKey, now.toIso8601String());
  }

  Future<void> clear() async {
    await _prefs.remove(_targetKey);
    await _prefs.remove(_appliedAtKey);
    await _prefs.remove(_dismissedAtKey);
  }

  DateTime? _latestDate(String a, String b) {
    final da = DateTime.tryParse(_prefs.getString(a) ?? '');
    final db = DateTime.tryParse(_prefs.getString(b) ?? '');
    if (da == null) return db;
    if (db == null) return da;
    return da.isAfter(db) ? da : db;
  }
}
