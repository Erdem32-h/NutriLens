import '../../activity/domain/health_data.dart';
import '../../fasting/domain/fasting_session.dart';
import '../../meals/domain/entities/meal_entry_entity.dart';
import '../../water/domain/water_day.dart';

/// Days shown in the feed, today included. Older meals live in the full meal list.
const feedDayCount = 30;

/// One thing the user did, placed on the feed at [at].
sealed class FeedItem {
  DateTime get at;
}

final class MealFeedItem extends FeedItem {
  final MealEntryEntity meal;
  MealFeedItem(this.meal);

  @override
  DateTime get at => meal.capturedAt;
}

/// A whole day of water: the log keeps one row per day, not one per glass.
final class WaterFeedItem extends FeedItem {
  final WaterDay water;
  WaterFeedItem(this.water);

  /// False when the glasses were written later than their day (queued widget
  /// taps): the stored time then says nothing about when they were drunk.
  bool get hasTime => waterDayKey(water.lastGlassAt!) == water.day;

  /// The row's own day decides where it goes, never the write time.
  @override
  DateTime get at => hasTime ? water.lastGlassAt! : DateTime.parse(water.day);
}

final class FastingFeedItem extends FeedItem {
  final FastingSession session;

  @override
  final DateTime at;

  FastingFeedItem(this.session, this.at);
}

/// Read from the phone's health data, so there is nothing to open or delete.
final class WorkoutFeedItem extends FeedItem {
  final Workout workout;
  WorkoutFeedItem(this.workout);

  @override
  DateTime get at => workout.end;
}

typedef FeedDay = ({DateTime date, List<FeedItem> items});

/// Newest day and newest item first. Days with nothing are left out.
List<FeedDay> buildFeed({
  required DateTime now,
  required List<MealEntryEntity> meals,
  List<WaterDay> waterDays = const [],
  FastingSession? activeFast,
  List<FastingSession> fastHistory = const [],
  List<Workout> workouts = const [],
}) {
  // Calendar arithmetic, not Duration: a DST day is not 24 hours long.
  final first = DateTime(now.year, now.month, now.day - (feedDayCount - 1));
  final items = <FeedItem>[
    for (final meal in meals) MealFeedItem(meal),
    for (final water in waterDays)
      if (water.glasses > 0 && water.lastGlassAt != null) WaterFeedItem(water),
    // A running fast belongs to today however long ago it started.
    if (activeFast != null) FastingFeedItem(activeFast, now),
    for (final fast in fastHistory)
      if (fast.endedAt case final end? when fast.id != activeFast?.id)
        FastingFeedItem(fast, end),
    for (final workout in workouts) WorkoutFeedItem(workout),
  ]..removeWhere((item) => item.at.isBefore(first));
  items.sort((a, b) => b.at.compareTo(a.at));

  final byDay = <DateTime, List<FeedItem>>{};
  for (final item in items) {
    final local = item.at.toLocal();
    (byDay[DateTime(local.year, local.month, local.day)] ??= []).add(item);
  }
  return [for (final e in byDay.entries) (date: e.key, items: e.value)];
}

/// Calories of the day's meals; 0 for a day without one. What a workout burned
/// is never taken off.
double feedDayCalories(FeedDay day) => day.items.whereType<MealFeedItem>().fold(
  0,
  (sum, item) => sum + item.meal.calories,
);
