import '../../features/product/domain/entities/nutriments_entity.dart';
import '../../features/profile/domain/personal_thresholds.dart';
import '../constants/health_filter_options.dart';

/// A nutrition priority the user can opt into.
enum FitCriterion {
  lowSugar,
  lowSalt,
  lowSatFat,
  highFiber,
  highProtein,
  avoidAdditives,
}

/// Traffic-light result of one criterion (or a hard filter conflict).
enum FitSignal { red, amber, green }

/// Overall personal fit. [notSuitable] = an allergen / diet / avoided
/// ingredient matched; [unknown] = nothing could be evaluated.
enum FitLevel { good, caution, notSuitable, unknown }

class FitReason {
  /// Set for nutrition priorities; null for a hard filter conflict.
  final FitCriterion? criterion;

  /// l10n key of the matched filter (e.g. `filterLactose`) for hard
  /// conflicts; null for nutrition priorities.
  final String? filterNameKey;

  final FitSignal signal;

  /// Measured value per 100 g / 100 ml, when the reason is numeric.
  final double? value;

  const FitReason({
    this.criterion,
    this.filterNameKey,
    required this.signal,
    this.value,
  });
}

class PersonalFit {
  final FitLevel level;

  /// 0–100, only when at least one priority was evaluated and there is no
  /// hard conflict. A hard conflict never gets a number: "not suitable" is
  /// binary, a score would suggest it is negotiable.
  final int? score;

  /// Sorted red → amber → green.
  final List<FitReason> reasons;

  const PersonalFit({required this.level, this.score, required this.reasons});
}

/// Personal suitability of a product or meal, kept fully separate from the
/// HP Score: the HP Score is the product's universal rating and is never
/// changed by personal preferences.
///
/// Thresholds are the UK FSA front-of-pack traffic-light values per 100 g
/// (drinks: per 100 ml values for sugar / salt / saturated fat). Fiber uses
/// the EU "source of" (3 g) / "high" (6 g) claim levels. Missing data is
/// never guessed: a criterion without a value is left out of the score.
abstract final class PersonalFitCalculator {
  static PersonalFit evaluate({
    required NutrimentsEntity per100g,
    required Set<FitCriterion> priorities,
    String? ingredientsText,
    List<String> additivesTags = const [],
    bool isBeverage = false,
    List<String> activeAllergens = const [],
    List<String> activeDiets = const [],
    List<String> activeOils = const [],
    List<String> activeChemicals = const [],
    PersonalThresholds thresholds = const PersonalThresholds(),
  }) {
    final conflicts = _hardConflicts(ingredientsText, [
      (activeAllergens, HealthFilterOptions.allergens),
      (activeDiets, HealthFilterOptions.diets),
      (activeOils, HealthFilterOptions.oils),
      (activeChemicals, HealthFilterOptions.chemicals),
    ]);
    if (conflicts.isNotEmpty) {
      return PersonalFit(level: FitLevel.notSuitable, reasons: conflicts);
    }

    final reasons = <FitReason>[
      for (final c in FitCriterion.values)
        if (priorities.contains(c))
          ?_evaluate(
            c,
            per100g,
            isBeverage,
            ingredientsText,
            additivesTags,
            thresholds,
          ),
    ]..sort((a, b) => a.signal.index.compareTo(b.signal.index));

    if (reasons.isEmpty) {
      return const PersonalFit(level: FitLevel.unknown, reasons: []);
    }

    final total = reasons.fold<int>(0, (sum, r) => sum + _points(r.signal));
    final score = (total / reasons.length).round();
    final hasRed = reasons.any((r) => r.signal == FitSignal.red);
    final level = !hasRed && score >= 75 ? FitLevel.good : FitLevel.caution;
    return PersonalFit(level: level, score: score, reasons: reasons);
  }

  static int _points(FitSignal s) => switch (s) {
    FitSignal.green => 100,
    FitSignal.amber => 50,
    FitSignal.red => 0,
  };

  static List<FitReason> _hardConflicts(
    String? ingredientsText,
    List<(List<String>, List<FilterOption>)> groups,
  ) {
    final text = ingredientsText?.toLowerCase().trim() ?? '';
    if (text.isEmpty) return const [];
    final out = <FitReason>[];
    for (final (activeIds, options) in groups) {
      for (final option in options) {
        if (!activeIds.contains(option.id)) continue;
        // Gluten is both an allergen and a diet: report it once.
        if (out.any((r) => r.filterNameKey == option.nameKey)) continue;
        final triggers = [...option.triggersTr, ...option.triggersEn];
        if (triggers.any(text.contains)) {
          out.add(
            FitReason(filterNameKey: option.nameKey, signal: FitSignal.red),
          );
        }
      }
    }
    return out;
  }

  static FitReason? _evaluate(
    FitCriterion c,
    NutrimentsEntity n,
    bool isBeverage,
    String? ingredientsText,
    List<String> additivesTags,
    PersonalThresholds thresholds,
  ) {
    switch (c) {
      case FitCriterion.lowSugar:
        final custom = thresholds.maxSugarPer100g;
        final high = custom != null
            ? (isBeverage ? custom * 0.5 : custom)
            : (isBeverage ? 11.25 : 22.5);
        final low = custom != null ? high * 0.35 : (isBeverage ? 2.5 : 5.0);
        return _lowerIsBetter(c, n.sugars, low: low, high: high);
      case FitCriterion.lowSalt:
        final custom = thresholds.maxSaltPer100g;
        final high = custom != null
            ? (isBeverage ? custom * 0.5 : custom)
            : (isBeverage ? 0.75 : 1.5);
        final low = custom != null ? high * 0.35 : 0.3;
        return _lowerIsBetter(c, n.salt, low: low, high: high);
      case FitCriterion.lowSatFat:
        final custom = thresholds.maxSatFatPer100g;
        final high = custom != null
            ? (isBeverage ? custom * 0.5 : custom)
            : (isBeverage ? 2.5 : 5.0);
        final low = custom != null ? high * 0.35 : (isBeverage ? 0.75 : 1.5);
        return _lowerIsBetter(c, n.saturatedFat, low: low, high: high);
      case FitCriterion.highFiber:
        if (isBeverage) return null;
        final good = thresholds.minFiberPer100g ?? 6.0;
        return _higherIsBetter(c, n.fiber, good: good, ok: good * 0.5);
      case FitCriterion.highProtein:
        if (isBeverage) return null;
        final good = thresholds.minProteinPer100g ?? 10.0;
        return _higherIsBetter(c, n.proteins, good: good, ok: good * 0.5);
      case FitCriterion.avoidAdditives:
        if (additivesTags.isNotEmpty) {
          return FitReason(
            criterion: c,
            signal: FitSignal.red,
            value: additivesTags.length.toDouble(),
          );
        }
        final known = ingredientsText != null && ingredientsText.trim() != '';
        return known
            ? FitReason(criterion: c, signal: FitSignal.green, value: 0)
            : null;
    }
  }

  /// Green at or below [low], red above [high], amber between.
  static FitReason? _lowerIsBetter(
    FitCriterion c,
    double? v, {
    required double low,
    required double high,
  }) {
    if (v == null) return null;
    final signal = v <= low
        ? FitSignal.green
        : v > high
        ? FitSignal.red
        : FitSignal.amber;
    return FitReason(criterion: c, signal: signal, value: v);
  }

  /// Green at or above [good], amber at or above [ok], red below.
  static FitReason? _higherIsBetter(
    FitCriterion c,
    double? v, {
    required double good,
    required double ok,
  }) {
    if (v == null) return null;
    final signal = v >= good
        ? FitSignal.green
        : v >= ok
        ? FitSignal.amber
        : FitSignal.red;
    return FitReason(criterion: c, signal: signal, value: v);
  }
}
