import '../../meals/domain/entities/calorie_chart_data.dart';
import 'health_data.dart';

/// Sleep that ends after this hour belongs to the next day.
const _sleepDayTurn = 18;

const _fullDay = Duration(hours: 24);

DateTime dayOf(DateTime t) {
  final local = t.toLocal();
  return DateTime(local.year, local.month, local.day);
}

/// Calendar arithmetic: adding 24 hours would drift on a clock change.
DateTime addDays(DateTime day, int count) =>
    DateTime(day.year, day.month, day.day + count);

Duration _lengthOf(DateTime day) => addDays(day, 1).difference(day);

/// Splits [from]..[to] so every query has equally long days. A clock-change
/// day is 23 or 25 hours long and gets its own span; otherwise every bucket
/// after it would start an hour off midnight. [dayLength] is for tests.
List<DaySpan> daySpans(
  DateTime from,
  DateTime to, {
  Duration Function(DateTime day)? dayLength,
}) {
  final lengthOf = dayLength ?? _lengthOf;
  final spans = <DaySpan>[];
  for (var day = from; day.isBefore(to); day = addDays(day, 1)) {
    final next = addDays(day, 1);
    final end = next.isBefore(to) ? next : to;
    final step = lengthOf(day);
    if (step == _fullDay && spans.isNotEmpty && spans.last.step == _fullDay) {
      spans.last = (start: spans.last.start, end: end, step: step);
    } else {
      spans.add((start: day, end: end, step: step));
    }
  }
  return spans;
}

/// The health services answer 0 for a day they have nothing for, so 0 is
/// dropped. The middle of a bucket says which day it covers.
DailyValues dailyTotals(
  Iterable<({DateTime start, DateTime end, double value})> buckets,
) {
  final totals = <DateTime, double>{};
  for (final (:start, :end, :value) in buckets) {
    if (value <= 0) continue;
    final day = dayOf(start.add(end.difference(start) ~/ 2));
    totals[day] = (totals[day] ?? 0) + value;
  }
  return totals;
}

DailyValues latestPerDay(Iterable<({DateTime at, double value})> points) {
  final sorted = points.toList()..sort((a, b) => a.at.compareTo(b.at));
  return {for (final p in sorted) dayOf(p.at): p.value};
}

DailyValues averagePerDay(Iterable<({DateTime at, double value})> points) {
  final byDay = <DateTime, List<double>>{};
  for (final p in points) {
    (byDay[dayOf(p.at)] ??= []).add(p.value);
  }
  return byDay.map((day, values) => MapEntry(day, _mean(values)));
}

double _mean(Iterable<double> values) =>
    values.reduce((a, b) => a + b) / values.length;

/// Minutes asleep per day. Phone and watch often write the same night, so
/// overlapping time counts once.
DailyValues sleepMinutesByDay(Iterable<SleepSpan> spans) {
  List<_Range> of(SleepKind kind) => [
    for (final s in spans)
      if (s.kind == kind && s.end.isAfter(s.start)) (s.start, s.end),
  ];

  final stages = of(SleepKind.asleep);
  final asleep = [...stages];
  final awake = _union(of(SleepKind.awake));
  for (final session in of(SleepKind.session)) {
    // Stages say more than the session around them.
    if (stages.any((a) => _overlap(a, session))) continue;
    asleep.addAll(_subtract(session, awake));
  }

  final byDay = <DateTime, List<_Range>>{};
  for (final range in asleep) {
    (byDay[_sleepDay(range.$2)] ??= []).add(range);
  }
  return byDay.map(
    (day, ranges) => MapEntry(
      day,
      _union(
            ranges,
          ).fold<int>(0, (sum, r) => sum + r.$2.difference(r.$1).inSeconds) /
          60,
    ),
  );
}

typedef _Range = (DateTime, DateTime);

bool _overlap(_Range a, _Range b) => a.$1.isBefore(b.$2) && b.$1.isBefore(a.$2);

DateTime _sleepDay(DateTime end) {
  final local = end.toLocal();
  final turn = DateTime(local.year, local.month, local.day, _sleepDayTurn);
  return addDays(dayOf(local), local.isAfter(turn) ? 1 : 0);
}

List<_Range> _union(List<_Range> ranges) {
  final sorted = [...ranges]..sort((a, b) => a.$1.compareTo(b.$1));
  final merged = <_Range>[];
  for (final range in sorted) {
    if (merged.isNotEmpty && !range.$1.isAfter(merged.last.$2)) {
      final last = merged.last;
      if (range.$2.isAfter(last.$2)) merged.last = (last.$1, range.$2);
    } else {
      merged.add(range);
    }
  }
  return merged;
}

/// [holes] must be sorted and disjoint.
List<_Range> _subtract(_Range range, List<_Range> holes) {
  final parts = <_Range>[];
  var from = range.$1;
  for (final hole in holes) {
    if (!_overlap(hole, range)) continue;
    if (hole.$1.isAfter(from)) parts.add((from, hole.$1));
    from = hole.$2;
  }
  if (from.isBefore(range.$2)) parts.add((from, range.$2));
  return parts;
}

/// Newest first. The same activity written by two apps keeps its longer copy.
List<Workout> mergeWorkouts(Iterable<Workout> workouts) {
  final longestFirst = workouts.toList()
    ..sort((a, b) => b.duration.compareTo(a.duration));
  final kept = <Workout>[];
  for (final w in longestFirst) {
    final copy = kept.any(
      (k) => k.kind == w.kind && _overlap((k.start, k.end), (w.start, w.end)),
    );
    if (!copy) kept.add(w);
  }
  return kept..sort((a, b) => b.end.compareTo(a.end));
}

/// Average of the days with a record. Today is still running, so it stays out
/// of the metrics that keep growing until midnight.
double? periodAverage(HealthMetric metric, DailyValues values, DateTime now) {
  final growing =
      metric == HealthMetric.steps || metric == HealthMetric.activeKcal;
  final today = dayOf(now);
  final counted = [
    for (final MapEntry(key: day, :value) in values.entries)
      if (!growing || day != today) value,
  ];
  return counted.isEmpty ? null : _mean(counted);
}

/// Chart values of the period starting at [start]; null where nothing was
/// recorded.
List<double?> healthBuckets(
  HealthMetric metric,
  CaloriePeriod period,
  DateTime start,
  DailyValues values,
  DateTime now,
) => switch (period) {
  CaloriePeriod.week => [for (var i = 0; i < 7; i++) values[addDays(start, i)]],
  CaloriePeriod.month => [
    for (var i = 0; i < DateTime(start.year, start.month + 1, 0).day; i++)
      values[addDays(start, i)],
  ],
  CaloriePeriod.year => [
    for (var month = 1; month <= 12; month++)
      periodAverage(metric, {
        for (final MapEntry(key: day, :value) in values.entries)
          if (day.year == start.year && day.month == month) day: value,
      }, now),
  ],
};

/// The newest value of today or the two days before it.
({DateTime day, double value})? recentRestingHeartRate(
  DailyValues values,
  DateTime now,
) {
  for (var back = 0; back <= 2; back++) {
    final day = addDays(dayOf(now), -back);
    if (values[day] case final value?) return (day: day, value: value);
  }
  return null;
}
