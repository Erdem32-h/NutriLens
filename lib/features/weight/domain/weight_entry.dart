/// One weigh-in. [day] is the local date (`yyyy-MM-dd`); one entry per day.
class WeightEntry {
  final String day;
  final double weightKg;

  /// Target weight as it was when this was logged — see
  /// `WeightEntries.targetWeightKg`.
  final double? targetWeightKg;

  const WeightEntry({
    required this.day,
    required this.weightKg,
    this.targetWeightKg,
  });
}
