import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderOrFamily;

import '../../../../core/providers/locale_provider.dart';
import '../../../meals/presentation/providers/meal_chart_provider.dart';
import '../../data/activity_settings_store.dart';
import '../../data/health_data_service.dart';
import '../../domain/health_data.dart';
import '../../domain/health_rules.dart';

/// 2 = sleep, resting heart rate, workouts and HRV on top of movement.
const currentHealthAccess = 2;

/// Days behind the feed and the "has any data" check, today included. Health
/// Connect doesn't go further back than this without another permission.
const recentHealthDays = 30;

final healthDataServiceProvider = Provider<HealthDataService>(
  (ref) => DeviceHealthDataService(),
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

/// [outdated]: connected before the newer data existed. [offer]: and hasn't
/// turned the one-time suggestion down.
final healthUpgradeProvider = Provider<({bool outdated, bool offer})>((ref) {
  final store = ref.watch(activitySettingsStoreProvider);
  final outdated =
      ref.watch(activityConnectedProvider) &&
      store.accessVersion < currentHealthAccess;
  return (outdated: outdated, offer: outdated && !store.offerDismissed);
});

/// Whether Android refuses part of the data; an iPhone doesn't tell.
final healthMissingAccessProvider = FutureProvider<bool>((ref) async {
  if (!ref.watch(activityConnectedProvider)) return false;
  return ref.watch(healthDataServiceProvider).hasMissingAccess();
});

/// The last [recentHealthDays] days, or null when not connected. One read for
/// the whole feed, so its numbers agree with each other.
final recentHealthProvider = FutureProvider<RecentHealth?>((ref) async {
  if (!ref.watch(activityConnectedProvider)) return null;
  final service = ref.watch(healthDataServiceProvider);
  final now = ref.watch(activityClockProvider)();
  final from = addDays(dayOf(now), 1 - recentHealthDays);
  final workouts = service.readWorkouts(from, now);
  final daily = await Future.wait([
    for (final metric in HealthMetric.values)
      service.readDaily(metric, from, now),
  ]);
  return RecentHealth(
    daily: Map.fromIterables(HealthMetric.values, daily),
    workouts: await workouts,
  );
});

/// The period picked in Trends, cut off at now; null when it can't be read.
final _periodProvider = Provider<({DateTime start, DateTime end})?>((ref) {
  if (!ref.watch(activityConnectedProvider)) return null;
  final range = ref.watch(trendsRangeProvider);
  final now = ref.watch(activityClockProvider)();
  final end = range.end.isBefore(now) ? range.end : now;
  return range.start.isBefore(end) ? (start: range.start, end: end) : null;
});

final periodHealthProvider = FutureProvider.family<DailyValues, HealthMetric>((
  ref,
  metric,
) async {
  final period = ref.watch(_periodProvider);
  if (period == null) return const {};
  return ref
      .watch(healthDataServiceProvider)
      .readDaily(metric, period.start, period.end);
});

final periodWorkoutsProvider = FutureProvider<List<Workout>>((ref) async {
  final period = ref.watch(_periodProvider);
  if (period == null) return const [];
  return ref
      .watch(healthDataServiceProvider)
      .readWorkouts(period.start, period.end);
});

/// Reads everything again. Takes `ref.invalidate`, from a widget or a
/// provider.
void refreshHealth(void Function(ProviderOrFamily provider) invalidate) {
  invalidate(healthMissingAccessProvider);
  invalidate(recentHealthProvider);
  invalidate(_periodProvider);
  invalidate(periodHealthProvider);
  invalidate(periodWorkoutsProvider);
}

class ActivityController {
  final Ref _ref;

  ActivityController(this._ref);

  ActivitySettingsStore get _store => _ref.read(activitySettingsStoreProvider);

  Future<bool> connect() async {
    if (!await _ref.read(healthDataServiceProvider).requestAccess()) {
      return false;
    }
    await _store.setConnected(true);
    await _store.setAccessVersion(currentHealthAccess);
    _settingsChanged();
    return true;
  }

  /// Asks a connected user for the newer data. Turning it down leaves what
  /// already works alone.
  Future<void> addAccess() async {
    await _ref.read(healthDataServiceProvider).requestAccess();
    await _store.setAccessVersion(currentHealthAccess);
    _settingsChanged();
  }

  Future<void> dismissOffer() async {
    await _store.dismissOffer();
    _ref.invalidate(healthUpgradeProvider);
  }

  Future<void> disconnect() async {
    await _store.setConnected(false);
    _settingsChanged();
  }

  void refresh() => refreshHealth(_ref.invalidate);

  void _settingsChanged() {
    _ref.invalidate(activityConnectedProvider);
    _ref.invalidate(healthUpgradeProvider);
    refresh();
  }
}

final activityControllerProvider = Provider<ActivityController>(
  ActivityController.new,
);
