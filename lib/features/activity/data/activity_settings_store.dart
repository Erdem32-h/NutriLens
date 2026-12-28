import 'package:shared_preferences/shared_preferences.dart';

/// Kullanıcının Health Connect / Apple Sağlık bağlantısını açıp açmadığı.
class ActivitySettingsStore {
  static const _connectedKey = 'activity_health_connected';
  static const _accessVersionKey = 'activity_health_access_version';
  static const _offerDismissedKey = 'activity_health_offer_dismissed';
  static const keys = <String>[
    _connectedKey,
    _accessVersionKey,
    _offerDismissedKey,
  ];

  final SharedPreferences _prefs;

  const ActivitySettingsStore(this._prefs);

  bool get isConnected => _prefs.getBool(_connectedKey) ?? false;

  Future<void> setConnected(bool value) => _prefs.setBool(_connectedKey, value);

  /// Which set of data the user was last asked about: 1 is steps and calories
  /// only, from before it was stored.
  int get accessVersion => _prefs.getInt(_accessVersionKey) ?? 1;

  Future<void> setAccessVersion(int value) =>
      _prefs.setInt(_accessVersionKey, value);

  bool get offerDismissed => _prefs.getBool(_offerDismissedKey) ?? false;

  Future<void> dismissOffer() => _prefs.setBool(_offerDismissedKey, true);
}
