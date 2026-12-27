import 'dart:math' as math;

import '../../water/domain/water_day.dart' show waterDayKey;
import 'weight_entry.dart';

const double kMinWeightKg = 30;
const double kMaxWeightKg = 300;

const _reminderHour = 9;
const _reminderWeeks = 4;

/// Differences below this are display noise (weights show one decimal).
const _epsilonKg = 0.05;

class WeightProgress {
  final double startKg;
  final double currentKg;
  final double targetKg;

  const WeightProgress({
    required this.startKg,
    required this.currentKg,
    required this.targetKg,
  });

  double get totalKg => (targetKg - startKg).abs();

  /// Distance covered towards the target; moving the other way reads as 0
  /// and overshooting as the full distance.
  double get doneKg {
    final moved = targetKg < startKg
        ? startKg - currentKg
        : currentKg - startKg;
    return moved.clamp(0, totalKg).toDouble();
  }

  double get fraction => doneKg / totalKg;

  bool get reached => totalKg - doneKg < _epsilonKg;
}

/// Progress towards [targetKg], or null when there is nothing to measure.
///
/// The start is the first entry of the latest unbroken run logged under this
/// same target, so changing the target restarts the bar instead of measuring
/// a new goal from an unrelated weight. [entries] must be ascending by day.
WeightProgress? weightProgress(List<WeightEntry> entries, double? targetKg) {
  if (targetKg == null || entries.isEmpty) return null;
  var start = entries.last;
  for (final entry in entries.reversed) {
    final t = entry.targetWeightKg;
    if (t == null || (t - targetKg).abs() >= _epsilonKg) break;
    start = entry;
  }
  if ((start.weightKg - targetKg).abs() < _epsilonKg) return null;
  return WeightProgress(
    startKg: start.weightKg,
    currentKg: entries.last.weightKg,
    targetKg: targetKg,
  );
}

/// Change between the first and last entry of the last [days] days, or null
/// with fewer than two entries in that window.
double? weightChange(List<WeightEntry> entries, DateTime now, {int days = 30}) {
  final recent = weightEntriesSince(entries, now, days);
  if (recent.length < 2) return null;
  return recent.last.weightKg - recent.first.weightKg;
}

/// Change by the last entry from [from] up to, not including, [to]. Measured
/// from the last entry before [from], so weekly weigh-ins show a change in
/// every week; without one, from the first entry inside. Null when there is
/// nothing to compare. [entries] are oldest first.
double? weightChangeBetween(
  List<WeightEntry> entries,
  DateTime from,
  DateTime to,
) {
  final inRange = weightEntriesBetween(entries, from, to);
  if (inRange.isEmpty) return null;
  final before = entries.where((e) => e.day.compareTo(waterDayKey(from)) < 0);
  if (before.isEmpty && inRange.length < 2) return null;
  final base = before.isEmpty ? inRange.first : before.last;
  return inRange.last.weightKg - base.weightKg;
}

/// Entries from [from] up to, not including, [to].
List<WeightEntry> weightEntriesBetween(
  List<WeightEntry> entries,
  DateTime from,
  DateTime to,
) {
  final first = waterDayKey(from);
  final end = waterDayKey(to);
  return [
    for (final e in entries)
      if (e.day.compareTo(first) >= 0 && e.day.compareTo(end) < 0) e,
  ];
}

List<WeightEntry> weightEntriesSince(
  List<WeightEntry> entries,
  DateTime now,
  int days,
) {
  final from = waterDayKey(DateTime(now.year, now.month, now.day - days));
  return [
    for (final e in entries)
      if (e.day.compareTo(from) >= 0) e,
  ];
}

/// Parses user input, or null if it is not a weight in range. Accepts a
/// comma (Turkish keyboards have no dot on the decimal pad) and Arabic
/// digits.
double? parseWeightKg(String input) {
  final normalized = input.trim().replaceAllMapped(RegExp('[٠-٩٫,]'), (m) {
    final char = m[0]!;
    if (char == ',' || char == '٫') return '.';
    return '${char.codeUnitAt(0) - 0x660}';
  });
  final value = double.tryParse(normalized);
  if (value == null || !value.isFinite) return null;
  if (value < kMinWeightKg || value > kMaxWeightKg) return null;
  return value;
}

/// Weekly 09:00 slots counted from the last weigh-in, future ones only.
/// Anchoring to [lastDay] rather than [now] keeps it weekly no matter how
/// often the app re-arms them, and silent after four ignored weeks.
List<DateTime> weightReminderTimes({
  required DateTime now,
  required String lastDay,
}) {
  final last = DateTime.parse(lastDay);
  return [
    for (var week = 1; week <= _reminderWeeks; week++)
      DateTime(last.year, last.month, last.day + 7 * week, _reminderHour),
  ].where((t) => t.isAfter(now)).toList();
}

/// Y-axis bounds for the chart: the data and target with some air around
/// them, never a flat line.
(double, double) weightAxisRange(Iterable<double> values) {
  final lo = values.reduce(math.min);
  final hi = values.reduce(math.max);
  final pad = math.max((hi - lo) * 0.15, 1.0);
  return (lo - pad, hi + pad);
}
