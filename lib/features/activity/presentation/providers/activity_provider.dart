import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/locale_provider.dart';
import '../../data/activity_settings_store.dart';
import '../../data/health_activity_service.dart';
import '../../domain/daily_activity.dart';

final healthActivityServiceProvider = Provider<HealthActivityService>(
  (ref) => DeviceHealthActivityService(),
);

final activitySettingsStoreProvider = Provider<ActivitySettingsStore>(
  (ref) => ActivitySettingsStore(ref.watch(sharedPreferencesProvider)),
);

final activityClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

final activityConnectedProvider = Provider<bool>(
  (ref) => ref.watch(activitySettingsStoreProvider).isConnected,
);

final todayActivityProvider = FutureProvider<DailyActivity?>((ref) async {
  final connected = ref.watch(activityConnectedProvider);
  if (!connected) return null;
  final now = ref.watch(activityClockProvider)();
  return ref.watch(healthActivityServiceProvider).readTodayActivity(now);
});

class ActivityController {
  final Ref _ref;

  ActivityController(this._ref);

  Future<bool> connect() async {
    final ok = await _ref
        .read(healthActivityServiceProvider)
        .requestReadAuthorization();
    if (!ok) return false;
    await _ref.read(activitySettingsStoreProvider).setConnected(true);
    _ref.invalidate(activityConnectedProvider);
    _ref.invalidate(todayActivityProvider);
    return true;
  }

  Future<void> disconnect() async {
    await _ref.read(activitySettingsStoreProvider).setConnected(false);
    _ref.invalidate(activityConnectedProvider);
    _ref.invalidate(todayActivityProvider);
  }

  void refresh() {
    _ref.invalidate(todayActivityProvider);
  }
}

final activityControllerProvider = Provider<ActivityController>(
  ActivityController.new,
);
