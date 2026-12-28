import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/features/activity/domain/health_data.dart';
import 'package:nutrilens/features/fasting/domain/fasting_session.dart';
import 'package:nutrilens/features/feed/domain/feed_item.dart';
import 'package:nutrilens/features/meals/domain/entities/meal_entry_entity.dart';
import 'package:nutrilens/features/product/domain/entities/nutriments_entity.dart';
import 'package:nutrilens/features/water/domain/water_day.dart';

final now = DateTime(2026, 12, 27, 15);

MealEntryEntity meal(DateTime at, {double kcal = 100}) => MealEntryEntity(
  id: at.toIso8601String(),
  userId: 'u',
  mealName: 'm',
  brand: 'b',
  mealType: MealType.lunch,
  capturedAt: at,
  ingredientsText: '',
  nutriments: const NutrimentsEntity(),
  calories: kcal,
  aiRawJson: '{}',
);

WaterDay water(int day, {int glasses = 5, DateTime? last}) => WaterDay(
  day: '2026-12-$day',
  glasses: glasses,
  goalGlasses: 8,
  lastGlassAt: last,
);

FastingSession fast(String id, DateTime start, [DateTime? end]) =>
    FastingSession(
      id: id,
      userId: 'u',
      startedAt: start,
      targetMinutes: 960,
      endedAt: end,
    );

void main() {
  test('günlere ayırır, yeniden eskiye', () {
    final feed = buildFeed(
      now: now,
      meals: [
        meal(DateTime(2026, 12, 26, 23, 59)),
        meal(DateTime(2026, 12, 27)),
        meal(DateTime(2026, 12, 27, 13, 5)),
      ],
    );
    expect(feed.map((d) => d.date), [
      DateTime(2026, 12, 27),
      DateTime(2026, 12, 26),
    ]);
    expect(feed.first.items.map((i) => i.at), [
      DateTime(2026, 12, 27, 13, 5),
      DateTime(2026, 12, 27),
    ]);
  });

  test('30 günden eskisi yok', () {
    final feed = buildFeed(
      now: now,
      meals: [
        meal(DateTime(2026, 11, 28)),
        meal(DateTime(2026, 11, 27, 23, 59)),
      ],
    );
    expect(feed.map((d) => d.date), [DateTime(2026, 11, 28)]);
  });

  test('boş gün listelenmez', () {
    final feed = buildFeed(
      now: now,
      meals: [meal(DateTime(2026, 12, 27, 9)), meal(DateTime(2026, 12, 24, 9))],
    );
    expect(feed, hasLength(2));
  });

  test('bardak 0 ya da lastGlassAt null ise su yok', () {
    final feed = buildFeed(
      now: now,
      meals: const [],
      waterDays: [
        water(27, glasses: 0, last: DateTime(2026, 12, 27, 9)),
        water(26),
      ],
    );
    expect(feed, isEmpty);
  });

  test('her günün suyu o güne tek satır', () {
    final feed = buildFeed(
      now: now,
      meals: const [],
      waterDays: [
        water(26, last: DateTime(2026, 12, 26, 20)),
        water(27, last: DateTime(2026, 12, 27, 14, 20)),
      ],
    );
    expect(feed, hasLength(2));
    expect(feed.first.items.single, isA<WaterFeedItem>());
    expect(feed.first.items.single.at, DateTime(2026, 12, 27, 14, 20));
  });

  // Widget taps are queued and written later, with the flush time.
  test('su kaydın kendi gününe düşer, yazıldığı güne değil', () {
    final feed = buildFeed(
      now: now,
      meals: [meal(DateTime(2026, 12, 26, 9))],
      waterDays: [water(26, last: DateTime(2026, 12, 27, 8))],
    );
    expect(feed.single.date, DateTime(2026, 12, 26));
    final row = feed.single.items.last as WaterFeedItem;
    expect(row.hasTime, isFalse);
  });

  test('aktif oruç bugünde, tekrarlanmaz', () {
    final active = fast('a', DateTime(2026, 12, 26, 20));
    final feed = buildFeed(
      now: now,
      meals: const [],
      activeFast: active,
      fastHistory: [active],
    );
    expect(feed.single.date, DateTime(2026, 12, 27));
    expect(feed.single.items, hasLength(1));
  });

  test('biten oruç bittiği günde görünür', () {
    final feed = buildFeed(
      now: now,
      meals: const [],
      fastHistory: [
        fast('b', DateTime(2026, 12, 25, 20), DateTime(2026, 12, 26, 12)),
      ],
    );
    expect(feed.single.date, DateTime(2026, 12, 26));
  });

  test('günün kalorisi yalnız öğünlerden', () {
    final day = buildFeed(
      now: now,
      meals: [
        meal(DateTime(2026, 12, 27, 9), kcal: 400),
        meal(DateTime(2026, 12, 27, 13), kcal: 320),
      ],
      waterDays: [water(27, last: DateTime(2026, 12, 27, 10))],
    ).single;
    expect(feedDayCalories(day), 720);

    final waterOnly = buildFeed(
      now: now,
      meals: [],
      waterDays: [water(27, last: DateTime(2026, 12, 27, 10))],
    ).single;
    expect(feedDayCalories(waterOnly), 0);
  });

  group('workouts', () {
    Workout run(DateTime start, DateTime end, {int? kcal}) =>
        Workout(kind: WorkoutKind.running, start: start, end: end, kcal: kcal);

    test('one past midnight shows once, on the day it ended', () {
      final feed = buildFeed(
        now: now,
        meals: const [],
        workouts: [
          run(DateTime(2026, 12, 26, 23, 30), DateTime(2026, 12, 27, 0, 20)),
        ],
      );
      expect(feed.single.date, DateTime(2026, 12, 27));
      expect(feed.single.items.single, isA<WorkoutFeedItem>());
    });

    test('older than the feed is left out', () {
      final old = DateTime(2026, 11, 26, 9);
      expect(
        buildFeed(now: now, meals: const [], workouts: [run(old, old)]),
        isEmpty,
      );
    });

    test('burned calories stay out of the total of the day', () {
      final feed = buildFeed(
        now: now,
        meals: [meal(DateTime(2026, 12, 27, 12), kcal: 400)],
        workouts: [
          run(
            DateTime(2026, 12, 27, 8),
            DateTime(2026, 12, 27, 8, 32),
            kcal: 290,
          ),
        ],
      );
      expect(feed.single.items, hasLength(2));
      expect(feedDayCalories(feed.single), 400);
    });
  });
}
