import '../constants/score_constants.dart';

/// Baseline snapshot of a product captured when the user favorites it (Faz D).
class ProductSnapshotData {
  final String barcode;
  final DateTime takenAt;
  final String? ingredientsText;
  final double? sugars;
  final double? salt;
  final double? saturatedFat;
  final List<String> additivesTags;
  final List<String> allergensTags;
  final String source;

  const ProductSnapshotData({
    required this.barcode,
    required this.takenAt,
    this.ingredientsText,
    this.sugars,
    this.salt,
    this.saturatedFat,
    this.additivesTags = const [],
    this.allergensTags = const [],
    this.source = 'Open Food Facts',
  });
}

enum IngredientChangeType {
  newAllergen,
  sugarIncreased,
  saltIncreased,
  satFatIncreased,
  newAdditive,
  ingredientsChanged,
}

class IngredientChange {
  final IngredientChangeType type;
  final String? detail;
  final double? oldValue;
  final double? newValue;

  const IngredientChange({
    required this.type,
    this.detail,
    this.oldValue,
    this.newValue,
  });
}

class IngredientChangeReport {
  final DateTime takenAt;
  final String source;
  final List<IngredientChange> changes;

  const IngredientChangeReport({
    required this.takenAt,
    required this.source,
    required this.changes,
  });

  bool get hasChanges => changes.isNotEmpty;
}

/// Pure, deterministic detector for meaningful formulation changes between a
/// user's saved [ProductSnapshotData] and the latest product data (Faz D).
///
/// Thresholds follow the NutriLens Faz D spec:
/// - New allergen tag → always flagged first.
/// - Sugar / salt / saturated fat increase ≥ 20% AND above an absolute floor
///   (sugar ≥ +2.0 g, salt ≥ +0.2 g, satFat ≥ +1.0 g per 100 g).
/// - New E-code additive in `additivesTags`.
/// - Substantial ingredients text change (Jaccard token similarity < 0.70).
/// - Missing data never fabricates a change.
abstract final class IngredientChangeDetector {
  static const double _relativeThreshold = 1.20;
  static const double _minSugarDelta = 2.0;
  static const double _minSaltDelta = 0.2;
  static const double _minSatFatDelta = 1.0;
  static const double _ingredientsSimilarityFloor = 0.70;

  static IngredientChangeReport? detect({
    required ProductSnapshotData baseline,
    required ProductSnapshotData current,
  }) {
    final changes = <IngredientChange>[];

    // 1. New allergens (highest priority)
    final oldAllergens = baseline.allergensTags
        .map(_cleanTag)
        .where((t) => t.isNotEmpty)
        .toSet();
    final newAllergens = current.allergensTags
        .map(_cleanTag)
        .where((t) => t.isNotEmpty)
        .toSet();
    for (final tag in newAllergens.difference(oldAllergens)) {
      changes.add(
        IngredientChange(type: IngredientChangeType.newAllergen, detail: tag),
      );
    }

    // 2. Meaningful nutrient increases (≥20% AND ≥ absolute floor)
    if (_meaningfulIncrease(baseline.sugars, current.sugars, _minSugarDelta)) {
      changes.add(
        IngredientChange(
          type: IngredientChangeType.sugarIncreased,
          oldValue: baseline.sugars,
          newValue: current.sugars,
        ),
      );
    }
    if (_meaningfulIncrease(baseline.salt, current.salt, _minSaltDelta)) {
      changes.add(
        IngredientChange(
          type: IngredientChangeType.saltIncreased,
          oldValue: baseline.salt,
          newValue: current.salt,
        ),
      );
    }
    if (_meaningfulIncrease(
      baseline.saturatedFat,
      current.saturatedFat,
      _minSatFatDelta,
    )) {
      changes.add(
        IngredientChange(
          type: IngredientChangeType.satFatIncreased,
          oldValue: baseline.saturatedFat,
          newValue: current.saturatedFat,
        ),
      );
    }

    // 3. New E-code additives
    final oldAdditives = baseline.additivesTags
        .map(_cleanTag)
        .where((t) => t.isNotEmpty)
        .toSet();
    final newAdditives = current.additivesTags
        .map(_cleanTag)
        .where((t) => t.isNotEmpty)
        .toSet();
    for (final code in newAdditives.difference(oldAdditives)) {
      changes.add(
        IngredientChange(
          type: IngredientChangeType.newAdditive,
          detail: code.toUpperCase(),
        ),
      );
    }

    // 4. Substantial ingredients text change (only when both non-empty)
    if (_substantialTextChange(
      baseline.ingredientsText,
      current.ingredientsText,
    )) {
      changes.add(
        const IngredientChange(type: IngredientChangeType.ingredientsChanged),
      );
    }

    if (changes.isEmpty) return null;
    return IngredientChangeReport(
      takenAt: baseline.takenAt,
      source: current.source,
      changes: changes,
    );
  }

  static bool _meaningfulIncrease(
    double? oldVal,
    double? newVal,
    double minDelta,
  ) {
    if (oldVal == null || newVal == null) return false;
    final delta = newVal - oldVal;
    if (delta < minDelta) return false;
    if (oldVal <= 0) return true;
    return newVal >= oldVal * _relativeThreshold;
  }

  static String _cleanTag(String raw) {
    var t = raw.trim().toLowerCase();
    final colon = t.indexOf(':');
    if (colon >= 0 && colon + 1 < t.length) {
      t = t.substring(colon + 1);
    }
    return t.replaceAll('-', ' ').trim();
  }

  static bool _substantialTextChange(String? oldText, String? newText) {
    final a = _tokenize(oldText);
    final b = _tokenize(newText);
    if (a.isEmpty || b.isEmpty) return false;
    final intersection = a.intersection(b).length;
    final union = a.union(b).length;
    if (union == 0) return false;
    final jaccard = intersection / union;
    return jaccard < _ingredientsSimilarityFloor;
  }

  static Set<String> _tokenize(String? raw) {
    if (raw == null || raw.trim().isEmpty) return const {};
    final norm = ScoreConstants.normalizeTurkish(raw);
    return norm
        .split(RegExp(r'[^a-z0-9çğıöşü]+'))
        .where((w) => w.length >= 2)
        .toSet();
  }
}
