/// Daily protein and fibre targets: general advice for healthy adults, not a
/// diet plan.
library;

/// EFSA population reference intake for adults (2012), per kg of body weight.
const double _proteinGramsPerKg = 0.83;

/// The protein reference on EU food labels, for when the weight is unknown.
/// Pairs with `kDefaultDailyCalories`, which comes from the same table.
const int _labelProteinGrams = 50;

/// WHO (2023): at least this much a day from the age of 10. EFSA gives adults
/// the same number.
const int kFiberTargetGrams = 25;

/// Null when [restricted] (see `isHealthRestricted`): with a condition such as
/// kidney disease or pregnancy the right amount is a doctor's call.
int? proteinTargetGrams({required double? weightKg, required bool restricted}) {
  if (restricted) return null;
  if (weightKg == null) return _labelProteinGrams;
  return (weightKg * _proteinGramsPerKg).round();
}

/// What the logged meals add up to for one nutrient.
class NutrientIntake {
  final double grams;

  /// Meals without a value. Counting them as zero would tell the user they ate
  /// less than they did, so the screen has to say it.
  final int unknownCount;

  const NutrientIntake._(this.grams, this.unknownCount);

  factory NutrientIntake.sum(Iterable<double?> values) => NutrientIntake._(
    values.fold(0, (total, value) => total + (value ?? 0)),
    values.where((value) => value == null).length,
  );
}
