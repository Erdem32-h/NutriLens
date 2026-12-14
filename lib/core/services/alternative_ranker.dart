import '../../features/product/domain/entities/product_entity.dart';
import '../../features/profile/domain/personal_thresholds.dart';
import '../constants/product_categories.dart';
import 'personal_fit_calculator.dart';

/// An alternative product paired with its computed [PersonalFit] so the UI
/// can display both the universal HP Score and why this product fits the user.
class RankedAlternative {
  final ProductEntity product;
  final PersonalFit fit;

  const RankedAlternative({required this.product, required this.fit});

  /// First green criterion reason (e.g. low sugar, high fiber), if any.
  FitReason? get highlightReason {
    for (final r in fit.reasons) {
      if (r.signal == FitSignal.green && r.criterion != null) return r;
    }
    return null;
  }
}

/// Ranks same-category product candidates for the current user:
///
/// 1. Hard conflicts (allergens, diets, avoided oils/chemicals) are always
///    excluded — safety filtering is never skipped or paywalled.
/// 2. Remaining items are sorted by personal fit score descending (items with
///    a score ahead of items with missing nutrition data), tie-breaking by
///    universal HP Score descending.
abstract final class AlternativeRanker {
  static List<RankedAlternative> rank({
    required List<ProductEntity> candidates,
    required Set<FitCriterion> priorities,
    List<String> activeAllergens = const [],
    List<String> activeDiets = const [],
    List<String> activeOils = const [],
    List<String> activeChemicals = const [],
    PersonalThresholds thresholds = const PersonalThresholds(),
    int limit = 5,
  }) {
    final ranked = <RankedAlternative>[];
    for (final product in candidates) {
      final fit = PersonalFitCalculator.evaluate(
        per100g: product.nutriments,
        priorities: priorities,
        ingredientsText: product.ingredientsText,
        additivesTags: product.additivesTags,
        isBeverage: ProductCategories.beverages.contains(product.category),
        activeAllergens: activeAllergens,
        activeDiets: activeDiets,
        activeOils: activeOils,
        activeChemicals: activeChemicals,
        thresholds: thresholds,
      );
      if (fit.level == FitLevel.notSuitable) continue;
      ranked.add(RankedAlternative(product: product, fit: fit));
    }

    ranked.sort((a, b) {
      final scoreA = a.fit.score ?? -1;
      final scoreB = b.fit.score ?? -1;
      if (scoreA != scoreB) return scoreB.compareTo(scoreA);

      final hpA = a.product.calculatedHpScore ?? -1;
      final hpB = b.product.calculatedHpScore ?? -1;
      return hpB.compareTo(hpA);
    });

    if (ranked.length <= limit) return ranked;
    return ranked.sublist(0, limit);
  }
}
