import 'package:nutrilens/features/activity/data/health_data_service.dart';
import 'package:nutrilens/features/activity/domain/health_data.dart';

/// In-memory health data. Reads keep to the asked days, like the real one.
class FakeHealthDataService implements HealthDataService {
  bool grant;
  bool missing;
  Map<HealthMetric, DailyValues> daily;
  List<Workout> workouts;

  /// Holds reads back until it completes.
  Future<void>? delay;

  int requests = 0;
  int reads = 0;

  FakeHealthDataService({
    this.grant = true,
    this.missing = false,
    this.daily = const {},
    this.workouts = const [],
  });

  @override
  Future<bool> requestAccess() async {
    requests++;
    return grant;
  }

  @override
  Future<bool> hasMissingAccess() async => missing;

  @override
  Future<DailyValues> readDaily(
    HealthMetric metric,
    DateTime from,
    DateTime to,
  ) async {
    reads++;
    await delay;
    return {
      for (final MapEntry(key: day, :value)
          in (daily[metric] ?? const {}).entries)
        if (!day.isBefore(from) && day.isBefore(to)) day: value,
    };
  }

  @override
  Future<List<Workout>> readWorkouts(DateTime from, DateTime to) async {
    reads++;
    await delay;
    return [
      for (final w in workouts)
        if (!w.end.isBefore(from) && w.end.isBefore(to)) w,
    ];
  }
}
