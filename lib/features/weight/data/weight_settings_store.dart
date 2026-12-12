import 'package:shared_preferences/shared_preferences.dart';

/// Device-global weight preferences. Cleared on "delete my data" (see
/// `UserDataDeletionService`).
class WeightSettingsStore {
  static const _reminderKey = 'weight_reminder_enabled';
  static const keys = [_reminderKey];

  final SharedPreferences _prefs;

  const WeightSettingsStore(this._prefs);

  bool get reminderEnabled => _prefs.getBool(_reminderKey) ?? false;

  Future<void> setReminderEnabled(bool enabled) =>
      _prefs.setBool(_reminderKey, enabled);
}
