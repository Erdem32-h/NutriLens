/// Pure cost-efficiency metrics for a shopping list item (P2 — Bütçe v0).
///
/// Computed strictly from the user-entered [priceTry] and the product's
/// nutrition per 100 g (no external price scraping). Missing or zero values
/// return `null` rather than guessing.
class ItemBudgetMetrics {
  final double priceTry;
  final double? costPer10gProtein;
  final double? costPer10gFiber;

  const ItemBudgetMetrics({
    required this.priceTry,
    this.costPer10gProtein,
    this.costPer10gFiber,
  });

  static ItemBudgetMetrics? compute({
    required double? priceTry,
    double? proteinPer100g,
    double? fiberPer100g,
  }) {
    if (priceTry == null || priceTry <= 0) return null;
    final proteinCost = (proteinPer100g != null && proteinPer100g > 0)
        ? (priceTry / proteinPer100g) * 10.0
        : null;
    final fiberCost = (fiberPer100g != null && fiberPer100g > 0)
        ? (priceTry / fiberPer100g) * 10.0
        : null;
    return ItemBudgetMetrics(
      priceTry: priceTry,
      costPer10gProtein: proteinCost,
      costPer10gFiber: fiberCost,
    );
  }
}
