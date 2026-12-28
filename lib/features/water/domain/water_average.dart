import 'water_day.dart';

/// Glasses per day over the days with water logged, or null without any.
/// A day whose glasses were all taken back counts as not logged: averaging
/// it in would read as "you drank less".
double? averageGlasses(Iterable<WaterDay> days) {
  final logged = [
    for (final day in days)
      if (day.glasses > 0) day.glasses,
  ];
  if (logged.isEmpty) return null;
  return logged.reduce((a, b) => a + b) / logged.length;
}
