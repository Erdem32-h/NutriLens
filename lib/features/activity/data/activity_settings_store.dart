import 'package:shared_preferences/shared_preferences.dart';

/// Kullanıcının Health Connect / Apple Sağlık bağlantısını açıp açmadığı.
class ActivitySettingsStore {
  static const _connectedKey = 'activity_health_connected';
  static const keys = <String>[_connectedKey];

  final SharedPreferences _prefs;

  const ActivitySettingsStore(this._prefs);

  bool get isConnected => _prefs.getBool(_connectedKey) ?? false;

  Future<void> setConnected(bool value) => _prefs.setBool(_connectedKey, value);
}
