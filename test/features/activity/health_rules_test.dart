import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/features/activity/domain/health_data.dart';
import 'package:nutrilens/features/activity/domain/health_rules.dart';
import 'package:nutrilens/features/meals/domain/entities/calorie_chart_data.dart';

DateTime dec(int day, [int hour = 0, int minute = 0]) =>
    DateTime(2026, 12, day, hour, minute);

SleepSpan asleep(DateTime start, DateTime end) =>
    (start: start, end: end, kind: SleepKind.asleep);
SleepSpan awake(DateTime start, DateTime end) =>
    (start: start, end: end, kind: SleepKind.awake);
SleepSpan session(DateTime start, DateTime end) =>
    (start: start, end: end, kind: SleepKind.session);

Workout workout(WorkoutKind kind, DateTime start, DateTime end) =>
    Workout(kind: kind, start: start, end: end);

void main() {
  const day = Duration(hours: 24);

  group('daySpans', () {
    test('ordinary days are read with one query', () {
      expect(daySpans(dec(1), dec(4)), [
        (start: dec(1), end: dec(4), step: day),
      ]);
    });

    test('a span ends where the read ends, even mid-day', () {
      expect(daySpans(dec(1), dec(2, 15)), [
        (start: dec(1), end: dec(2, 15), step: day),
      ]);
    });

    test('a clock-change day is read on its own with its real length', () {
      const short = Duration(hours: 23);
      final spans = daySpans(
        dec(1),
        dec(4),
        dayLength: (d) => d == dec(2) ? short : day,
      );
      expect(spans, [
        (start: dec(1), end: dec(2), step: day),
        (start: dec(2), end: dec(3), step: short),
        (start: dec(3), end: dec(4), step: day),
      ]);
    });

    test('nothing to read gives no span', () {
      expect(daySpans(dec(4), dec(4)), isEmpty);
    });
  });

  group('dailyTotals', () {
    test('0 means no record, so the day is left out', () {
      expect(
        dailyTotals([
          (start: dec(1), end: dec(2), value: 0),
          (start: dec(2), end: dec(3), value: 4200),
        ]),
        {dec(2): 4200},
      );
    });

    test('a bucket shifted by a clock change belongs to the day it covers', () {
      expect(dailyTotals([(start: dec(1, 23), end: dec(2, 23), value: 900)]), {
        dec(2): 900,
      });
    });
  });

  test('latestPerDay keeps the last value of each day', () {
    expect(
      latestPerDay([
        (at: dec(1, 20), value: 61),
        (at: dec(1, 8), value: 58),
        (at: dec(2, 8), value: 57),
      ]),
      {dec(1): 61, dec(2): 57},
    );
  });

  test('averagePerDay averages the values of each day', () {
    expect(
      averagePerDay([(at: dec(1, 2), value: 40), (at: dec(1, 5), value: 50)]),
      {dec(1): 45},
    );
  });

  group('sleep', () {
    double? on(int day, List<SleepSpan> spans) =>
        sleepMinutesByDay(spans)[dec(day)];

    test('a night belongs to the day you woke up', () {
      expect(on(27, [asleep(dec(26, 23), dec(27, 7))]), 480);
    });

    test('two sources over the same night are not added up', () {
      expect(
        on(27, [
          asleep(dec(26, 23), dec(27, 7)),
          asleep(dec(26, 23, 30), dec(27, 7, 30)),
        ]),
        510,
      );
    });

    test('time awake between stages is not sleep', () {
      expect(
        on(27, [
          asleep(dec(26, 23), dec(27, 3)),
          awake(dec(27, 3), dec(27, 3, 20)),
          asleep(dec(27, 3, 20), dec(27, 7)),
        ]),
        460,
      );
    });

    test('without stages the session counts, minus time awake', () {
      expect(
        on(27, [
          session(dec(26, 23), dec(27, 7)),
          awake(dec(27, 3), dec(27, 3, 30)),
        ]),
        450,
      );
    });

    test('a session is ignored when another source has stages for it', () {
      expect(
        on(27, [
          session(dec(26, 22), dec(27, 8)),
          asleep(dec(26, 23), dec(27, 7)),
        ]),
        480,
      );
    });

    test('a nap adds to the same day', () {
      expect(
        on(27, [
          asleep(dec(26, 23), dec(27, 7)),
          asleep(dec(27, 13), dec(27, 14)),
        ]),
        540,
      );
    });

    test('the day turns at 18:00, 18:00 itself still counting back', () {
      expect(on(27, [asleep(dec(27, 17), dec(27, 18))]), 60);
      expect(on(28, [asleep(dec(27, 17, 30), dec(27, 18, 30))]), 60);
    });

    test('only time awake is no sleep record', () {
      expect(sleepMinutesByDay([awake(dec(27, 3), dec(27, 4))]), isEmpty);
    });
  });

  group('mergeWorkouts', () {
    test('the same run from two apps shows once, the longer one', () {
      final merged = mergeWorkouts([
        workout(WorkoutKind.running, dec(27, 18, 1), dec(27, 18, 30)),
        workout(WorkoutKind.running, dec(27, 18), dec(27, 18, 32)),
      ]);
      expect(merged.single.duration, const Duration(minutes: 32));
    });

    test('different kinds or separate times both stay, newest first', () {
      final merged = mergeWorkouts([
        workout(WorkoutKind.running, dec(27, 18), dec(27, 18, 30)),
        workout(WorkoutKind.yoga, dec(27, 18, 20), dec(27, 19)),
        workout(WorkoutKind.running, dec(27, 18, 30), dec(27, 18, 50)),
      ]);
      expect(merged.map((w) => w.end), [
        dec(27, 19),
        dec(27, 18, 50),
        dec(27, 18, 30),
      ]);
    });
  });

  group('periodAverage', () {
    final now = dec(28, 10);

    test('unfinished today stays out of steps and calories', () {
      final values = {dec(27): 8000.0, dec(28): 1000.0};
      expect(periodAverage(HealthMetric.steps, values, now), 8000);
      expect(periodAverage(HealthMetric.activeKcal, values, now), 8000);
      expect(periodAverage(HealthMetric.steps, {dec(28): 1000}, now), isNull);
    });

    test('last night counts', () {
      expect(
        periodAverage(HealthMetric.sleep, {dec(27): 400, dec(28): 500}, now),
        450,
      );
    });

    test('nothing recorded has no average', () {
      expect(periodAverage(HealthMetric.hrv, const {}, now), isNull);
    });
  });

  group('healthBuckets', () {
    final now = dec(30, 10);

    test('a week has 7 days and gaps stay empty', () {
      expect(
        healthBuckets(HealthMetric.steps, CaloriePeriod.week, dec(28), {
          dec(28): 5000,
          dec(30): 900,
        }, now),
        [5000, null, 900, null, null, null, null],
      );
    });

    test('a month has as many days as it has', () {
      expect(
        healthBuckets(
          HealthMetric.sleep,
          CaloriePeriod.month,
          DateTime(2027, 2),
          const {},
          now,
        ),
        hasLength(28),
      );
    });

    test('a year shows the daily average of each month', () {
      final buckets = healthBuckets(
        HealthMetric.steps,
        CaloriePeriod.year,
        DateTime(2026),
        {DateTime(2026, 11, 3): 4000, dec(28): 6000, dec(29): 8000, dec(30): 1},
        now,
      );
      expect(buckets, hasLength(12));
      expect(buckets[9], isNull);
      expect(buckets[10], 4000);
      expect(buckets[11], 7000);
    });
  });

  group('recentRestingHeartRate', () {
    final now = dec(28, 10);

    test('takes the newest of today and the two days before', () {
      expect(recentRestingHeartRate({dec(26): 60, dec(27): 58}, now), (
        day: dec(27),
        value: 58,
      ));
      expect(recentRestingHeartRate({dec(26): 60}, now)?.day, dec(26));
    });

    test('an older value is not shown as current', () {
      expect(recentRestingHeartRate({dec(25): 60}, now), isNull);
    });
  });
}
