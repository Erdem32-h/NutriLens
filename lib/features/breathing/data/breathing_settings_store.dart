import 'package:shared_preferences/shared_preferences.dart';

import '../domain/breathing_method.dart';

const int kDefaultBreathingGoal = 5;
const int kMinBreathingGoal = 1;
const int kMaxBreathingGoal = 10;

/// 20:00.
const int kDefaultBreathingReminderMinute = 20 * 60;

/// Device-global breathing preferences. Cleared on "delete my data" (see
/// `UserDataDeletionService`).
class BreathingSettingsStore {
  static const _goalKey = 'breathing_goal_sets';
  static const _methodKey = 'breathing_method';
  static const _easyKey = 'breathing_easy';
  static const _reminderKey = 'breathing_reminder_enabled';
  static const _reminderMinuteKey = 'breathing_reminder_minute';
  static const _safetySeenKey = 'breathing_safety_seen';
  static const keys = [
    _goalKey,
    _methodKey,
    _easyKey,
    _reminderKey,
    _reminderMinuteKey,
    _safetySeenKey,
  ];

  final SharedPreferences _prefs;

  const BreathingSettingsStore(this._prefs);

  int get goal => _prefs.getInt(_goalKey) ?? kDefaultBreathingGoal;

  Future<void> setGoal(int sets) =>
      _prefs.setInt(_goalKey, sets.clamp(kMinBreathingGoal, kMaxBreathingGoal));

  /// The last method used, so the feed card can start it straight away.
  BreathingMethod get method =>
      BreathingMethod.values.asNameMap()[_prefs.getString(_methodKey)] ??
      BreathingMethod.even;

  Future<void> setMethod(BreathingMethod method) =>
      _prefs.setString(_methodKey, method.name);

  bool get easy => _prefs.getBool(_easyKey) ?? false;

  Future<void> setEasy(bool easy) => _prefs.setBool(_easyKey, easy);

  bool get reminderEnabled => _prefs.getBool(_reminderKey) ?? false;

  Future<void> setReminderEnabled(bool enabled) =>
      _prefs.setBool(_reminderKey, enabled);

  int get reminderMinute =>
      _prefs.getInt(_reminderMinuteKey) ?? kDefaultBreathingReminderMinute;

  Future<void> setReminderMinute(int minute) =>
      _prefs.setInt(_reminderMinuteKey, minute);

  bool get safetySeen => _prefs.getBool(_safetySeenKey) ?? false;

  Future<void> markSafetySeen() => _prefs.setBool(_safetySeenKey, true);
}
