/// Bugünün cihazdaki aktivite özeti (Health Connect / Apple Health salt okuma).
class DailyActivity {
  final int steps;
  final int activeCaloriesKcal;
  final DateTime fetchedAt;

  const DailyActivity({
    required this.steps,
    required this.activeCaloriesKcal,
    required this.fetchedAt,
  });
}
