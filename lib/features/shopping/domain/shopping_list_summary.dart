import '../../../core/services/personal_fit_calculator.dart';

/// Input projection for one shopping list row when building the list summary.
class ShoppingSummaryItem {
  final bool checked;
  final double? hpScore;
  final FitLevel fitLevel;
  final double? priceTry;

  const ShoppingSummaryItem({
    required this.checked,
    this.hpScore,
    this.fitLevel = FitLevel.unknown,
    this.priceTry,
  });
}

/// Aggregated health overview of a shopping list (Faz C).
///
/// Never hides allergen/diet conflicts inside an average: [unsuitableCount]
/// is reported separately so the UI always surfaces it first.
class ShoppingListSummary {
  final int totalCount;
  final int checkedCount;
  final int scoredCount;
  final double? averageHpScore;
  final int unsuitableCount;
  final double? totalPriceTry;

  const ShoppingListSummary({
    required this.totalCount,
    required this.checkedCount,
    required this.scoredCount,
    required this.averageHpScore,
    required this.unsuitableCount,
    this.totalPriceTry,
  });

  static ShoppingListSummary compute(List<ShoppingSummaryItem> items) {
    var checkedCount = 0;
    var scoredCount = 0;
    var hpSum = 0.0;
    var unsuitableCount = 0;
    var pricedCount = 0;
    var priceSum = 0.0;

    for (final item in items) {
      if (item.checked) checkedCount++;
      if (item.hpScore != null) {
        scoredCount++;
        hpSum += item.hpScore!;
      }
      if (item.fitLevel == FitLevel.notSuitable) {
        unsuitableCount++;
      }
      if (item.priceTry != null && item.priceTry! > 0) {
        pricedCount++;
        priceSum += item.priceTry!;
      }
    }

    return ShoppingListSummary(
      totalCount: items.length,
      checkedCount: checkedCount,
      scoredCount: scoredCount,
      averageHpScore: scoredCount > 0 ? hpSum / scoredCount : null,
      unsuitableCount: unsuitableCount,
      totalPriceTry: pricedCount > 0 ? priceSum : null,
    );
  }
}
