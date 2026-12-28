/// What is read from Health Connect / Apple Health. Shown on the device only:
/// never stored, sent to a server or put in analytics.
enum HealthMetric { steps, activeKcal, sleep, restingHeartRate, hrv }

enum WorkoutKind {
  walking,
  running,
  cycling,
  swimming,
  hiking,
  strength,
  yoga,
  other,
}

class Workout {
  final WorkoutKind kind;
  final DateTime start;
  final DateTime end;
  final double? distanceMeters;
  final int? kcal;

  const Workout({
    required this.kind,
    required this.start,
    required this.end,
    this.distanceMeters,
    this.kcal,
  });

  Duration get duration => end.difference(start);
}

/// One value per local day, keyed by its midnight. A day without a record is
/// absent, never 0. Sleep is in minutes.
typedef DailyValues = Map<DateTime, double>;

/// [session] is a whole night as written by apps that don't track stages.
enum SleepKind { asleep, awake, session }

typedef SleepSpan = ({DateTime start, DateTime end, SleepKind kind});

/// Days that can be read with one query, [step] being the length of each.
typedef DaySpan = ({DateTime start, DateTime end, Duration step});

/// The last 30 days, today included.
class RecentHealth {
  final Map<HealthMetric, DailyValues> daily;
  final List<Workout> workouts;

  const RecentHealth({this.daily = const {}, this.workouts = const []});

  DailyValues valuesOf(HealthMetric metric) => daily[metric] ?? const {};

  bool has(HealthMetric metric) => valuesOf(metric).isNotEmpty;

  bool get isEmpty =>
      workouts.isEmpty && daily.values.every((values) => values.isEmpty);
}
