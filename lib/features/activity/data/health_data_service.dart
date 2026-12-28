import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:health/health.dart';

import '../domain/health_data.dart';
import '../domain/health_rules.dart';

/// Read-only view of Health Connect (Android) and Apple Health (iPhone).
///
/// Values stay on the device: nothing here may be stored, sent to a server or
/// written to analytics, and the log only ever gets the kind of an error.
abstract interface class HealthDataService {
  /// Opens the system permission sheet. True when at least one kind of data
  /// can be read afterwards.
  Future<bool> requestAccess();

  /// Whether Android refuses some of the data. An iPhone never tells, so it
  /// is always false there.
  Future<bool> hasMissingAccess();

  /// Values of the days in [from]..[to] ([to] exclusive); empty when they
  /// can't be read.
  Future<DailyValues> readDaily(
    HealthMetric metric,
    DateTime from,
    DateTime to,
  );

  /// Workouts that ended in [from]..[to], newest first.
  Future<List<Workout>> readWorkouts(DateTime from, DateTime to);
}

class DeviceHealthDataService implements HealthDataService {
  final Health _health;
  final bool _isAndroid;
  bool _configured = false;

  DeviceHealthDataService({Health? health, bool? isAndroid})
    : _health = health ?? Health(),
      _isAndroid = isAndroid ?? Platform.isAndroid;

  /// First set of permissions: movement, sleep, resting heart rate.
  List<HealthDataType> get _basicTypes => [
    HealthDataType.STEPS,
    HealthDataType.ACTIVE_ENERGY_BURNED,
    _sleepType,
    HealthDataType.RESTING_HEART_RATE,
  ];

  /// Second set, kept apart so a release can leave it out: empty this list
  /// and drop the matching block of AndroidManifest.xml.
  List<HealthDataType> get _extendedTypes => [..._workoutTypes, _hrvType];

  /// The plugin also reads distance and calories for a workout on Android
  /// and returns nothing when either is refused.
  List<HealthDataType> get _workoutTypes => [
    HealthDataType.WORKOUT,
    if (_isAndroid) ...[
      HealthDataType.DISTANCE_DELTA,
      HealthDataType.TOTAL_CALORIES_BURNED,
    ],
  ];

  HealthDataType get _sleepType =>
      _isAndroid ? HealthDataType.SLEEP_SESSION : HealthDataType.SLEEP_ASLEEP;

  HealthDataType get _hrvType => _isAndroid
      ? HealthDataType.HEART_RATE_VARIABILITY_RMSSD
      : HealthDataType.HEART_RATE_VARIABILITY_SDNN;

  List<HealthDataType> get _allTypes => [..._basicTypes, ..._extendedTypes];

  Future<void> _ensureConfigured() async {
    if (_configured) return;
    await _health.configure();
    _configured = true;
  }

  /// [fallback] on any failure, `Error`s included: the plugin throws
  /// `UnsupportedError` where Health Connect isn't installed.
  Future<T> _guard<T>(T fallback, Future<T> Function() read) async {
    try {
      await _ensureConfigured();
      return await read();
    } catch (e) {
      debugPrint('[Health] read failed: ${e.runtimeType}');
      return fallback;
    }
  }

  Future<bool?> _permission(List<HealthDataType> types) =>
      _health.hasPermissions(
        types,
        permissions: List.filled(types.length, HealthDataAccess.READ),
      );

  /// An iPhone answers null rather than reveal a refusal, so only a certain
  /// "no" counts as one.
  Future<bool> _canRead(List<HealthDataType> types) async =>
      await _permission(types) != false;

  @override
  Future<bool> requestAccess() => _guard(false, () async {
    final types = _allTypes;
    if (await _permission(types) == true) return true;
    final granted = await _health.requestAuthorization(
      types,
      permissions: List.filled(types.length, HealthDataAccess.READ),
    );
    if (granted) return true;
    for (final type in types) {
      if (await _permission([type]) == true) return true;
    }
    return false;
  });

  @override
  Future<bool> hasMissingAccess() =>
      _guard(false, () async => _isAndroid && !await _canRead(_allTypes));

  @override
  Future<DailyValues> readDaily(
    HealthMetric metric,
    DateTime from,
    DateTime to,
  ) => _guard(const {}, () async {
    final values = await switch (metric) {
      HealthMetric.steps => _readTotals(HealthDataType.STEPS, from, to),
      HealthMetric.activeKcal => _readTotals(
        HealthDataType.ACTIVE_ENERGY_BURNED,
        from,
        to,
      ),
      HealthMetric.sleep => _readSleep(from, to),
      HealthMetric.restingHeartRate => _readPoints(
        HealthDataType.RESTING_HEART_RATE,
        from,
        to,
        latestPerDay,
      ),
      HealthMetric.hrv => _readPoints(_hrvType, from, to, averagePerDay),
    };
    // An iPhone can add the bucket that starts at [to].
    return {
      for (final MapEntry(key: day, :value) in values.entries)
        if (!day.isBefore(from) && day.isBefore(to)) day: value,
    };
  });

  /// Day totals worked out by the health service, which knows not to count
  /// the phone and the watch twice.
  Future<DailyValues> _readTotals(
    HealthDataType type,
    DateTime from,
    DateTime to,
  ) async {
    if (!await _canRead([type])) return const {};
    final buckets = <({DateTime start, DateTime end, double value})>[];
    for (final span in daySpans(from, to)) {
      final points = await _health.getHealthIntervalDataFromTypes(
        types: [type],
        startDate: span.start,
        endDate: span.end,
        interval: span.step.inSeconds,
      );
      for (final p in points) {
        if (_numberOf(p) case final value?) {
          buckets.add((start: p.dateFrom, end: p.dateTo, value: value));
        }
      }
    }
    return dailyTotals(buckets);
  }

  Future<DailyValues> _readPoints(
    HealthDataType type,
    DateTime from,
    DateTime to,
    DailyValues Function(Iterable<({DateTime at, double value})>) perDay,
  ) async {
    if (!await _canRead([type])) return const {};
    final points = await _read([type], from, to);
    return perDay([
      for (final p in points)
        if (_numberOf(p) case final value?) (at: p.dateFrom, value: value),
    ]);
  }

  Future<DailyValues> _readSleep(DateTime from, DateTime to) async {
    // One permission covers every sleep type.
    if (!await _canRead([_sleepType])) return const {};
    final kinds = {
      HealthDataType.SLEEP_ASLEEP: SleepKind.asleep,
      HealthDataType.SLEEP_LIGHT: SleepKind.asleep,
      HealthDataType.SLEEP_DEEP: SleepKind.asleep,
      HealthDataType.SLEEP_REM: SleepKind.asleep,
      if (_isAndroid) ...{
        HealthDataType.SLEEP_AWAKE: SleepKind.awake,
        HealthDataType.SLEEP_AWAKE_IN_BED: SleepKind.awake,
        HealthDataType.SLEEP_OUT_OF_BED: SleepKind.awake,
        HealthDataType.SLEEP_SESSION: SleepKind.session,
      },
    };
    final points = await _read(
      kinds.keys.toList(),
      // The night of the first day started the evening before.
      DateTime(from.year, from.month, from.day - 1, 18),
      to,
    );
    return sleepMinutesByDay([
      for (final p in points)
        (start: p.dateFrom, end: p.dateTo, kind: kinds[p.type]!),
    ]);
  }

  @override
  Future<List<Workout>> readWorkouts(DateTime from, DateTime to) =>
      _guard(const [], () async {
        final needed = [
          ..._workoutTypes,
          // Read by the plugin along with every workout.
          if (_isAndroid) HealthDataType.STEPS,
        ];
        if (!await _canRead(needed)) return const [];
        // A day early, for the one that ran past midnight into [from].
        final points = await _read(
          [HealthDataType.WORKOUT],
          DateTime(from.year, from.month, from.day - 1),
          to,
        );
        final workouts = mergeWorkouts([
          for (final p in points)
            if (p.value case final WorkoutHealthValue value
                when !p.dateTo.isBefore(from) && p.dateTo.isBefore(to))
              Workout(
                kind: _kindOf(value.workoutActivityType),
                start: p.dateFrom,
                end: p.dateTo,
                distanceMeters: _recorded(value.totalDistance)?.toDouble(),
                kcal: _recorded(value.totalEnergyBurned),
              ),
        ]);
        return _isAndroid
            ? [for (final w in workouts) await _withOwnTotals(w)]
            : workouts;
      });

  /// On Android the plugin adds up what every app wrote during the workout,
  /// so two apps would double it. Health Connect's own total doesn't.
  Future<Workout> _withOwnTotals(Workout workout) async {
    Future<double?> total(HealthDataType type) async {
      final points = await _health.getHealthIntervalDataFromTypes(
        types: [type],
        startDate: workout.start,
        endDate: workout.end,
        interval: max(1, workout.duration.inSeconds),
      );
      final sum = points.map(_numberOf).nonNulls.fold(0.0, (a, b) => a + b);
      return sum > 0 ? sum : null;
    }

    return Workout(
      kind: workout.kind,
      start: workout.start,
      end: workout.end,
      distanceMeters: workout.distanceMeters == null
          ? null
          : await total(HealthDataType.DISTANCE_DELTA),
      kcal: workout.kcal == null
          ? null
          : (await total(HealthDataType.TOTAL_CALORIES_BURNED))?.round(),
    );
  }

  Future<List<HealthDataPoint>> _read(
    List<HealthDataType> types,
    DateTime from,
    DateTime to,
  ) => _health.getHealthDataFromTypes(
    types: types,
    startTime: from,
    endTime: to,
  );

  static double? _numberOf(HealthDataPoint point) => switch (point.value) {
    NumericHealthValue(:final numericValue) => numericValue.toDouble(),
    _ => null,
  };

  static int? _recorded(int? value) =>
      value == null || value <= 0 ? null : value;

  static WorkoutKind _kindOf(HealthWorkoutActivityType type) => switch (type) {
    HealthWorkoutActivityType.WALKING ||
    HealthWorkoutActivityType.WALKING_TREADMILL => WorkoutKind.walking,
    HealthWorkoutActivityType.RUNNING ||
    HealthWorkoutActivityType.RUNNING_TREADMILL => WorkoutKind.running,
    HealthWorkoutActivityType.BIKING ||
    HealthWorkoutActivityType.BIKING_STATIONARY => WorkoutKind.cycling,
    HealthWorkoutActivityType.SWIMMING ||
    HealthWorkoutActivityType.SWIMMING_OPEN_WATER ||
    HealthWorkoutActivityType.SWIMMING_POOL => WorkoutKind.swimming,
    HealthWorkoutActivityType.HIKING => WorkoutKind.hiking,
    HealthWorkoutActivityType.STRENGTH_TRAINING ||
    HealthWorkoutActivityType.FUNCTIONAL_STRENGTH_TRAINING ||
    HealthWorkoutActivityType.TRADITIONAL_STRENGTH_TRAINING ||
    HealthWorkoutActivityType.WEIGHTLIFTING => WorkoutKind.strength,
    HealthWorkoutActivityType.YOGA => WorkoutKind.yoga,
    _ => WorkoutKind.other,
  };
}
