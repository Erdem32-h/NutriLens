import 'dart:math';

import '../../config/drift/app_database.dart';
import '../constants/score_constants.dart';
import '../../features/product/domain/entities/nutriments_entity.dart';
import 'nova_derivation.dart';

class HpScoreResult {
  final double hpScore;
  final double chemicalLoad;
  final double? riskFactor;
  final double? nutriFactor;
  final bool isPartial;
  final int gaugeLevel;

  const HpScoreResult({
    required this.hpScore,
    required this.chemicalLoad,
    this.riskFactor,
    this.nutriFactor,
    required this.isPartial,
    required this.gaugeLevel,
  });
}

class HpScoreCalculator {
  final AppDatabase _db;

  static final RegExp _eCodePattern = RegExp(r'^e(\d{3,4}[a-z]?)$');
  static final RegExp _extractECodePattern = RegExp(
    r'\bE[\s\-]?(\d{3,4}[a-z]?)\b',
    caseSensitive: false,
  );
  static final RegExp _parenPattern = RegExp(r'\s*\([^)]*\)');
  static final RegExp _refinedFlourUnPattern = RegExp(
    r'(^|[^a-z])un([^a-z]|$)',
  );

  List<({String eNumber, List<String> normNames})>? _cachedNameIndex;
  Map<String, int>? _cachedRiskByCode;

  HpScoreCalculator(this._db);

  /// Normalize E-code tags from various formats to "E471" format.
  /// Handles: "en:e471", "E471", "e471", "E 471", "E-471"
  static String normalizeECode(String tag) {
    var code = tag.trim().toLowerCase();
    // Remove "en:" prefix from OFF format
    if (code.startsWith('en:')) {
      code = code.substring(3);
    }
    // Remove spaces and hyphens
    code = code.replaceAll(' ', '').replaceAll('-', '');
    // Ensure starts with 'e' followed by digits
    final match = _eCodePattern.firstMatch(code);
    if (match == null) return tag; // Return original if no match
    return 'E${match.group(1)!}';
  }

  /// Extract E-codes from free-text ingredients.
  /// Finds patterns like: E471, E 150d, E-330, (E211), e621
  static List<String> extractECodesFromText(String? ingredientsText) {
    if (ingredientsText == null || ingredientsText.isEmpty) return [];

    final matches = _extractECodePattern.allMatches(ingredientsText);

    final codes = <String>{};
    for (final m in matches) {
      final digits = m.group(1);
      if (digits != null) {
        codes.add('E$digits');
      }
    }
    return codes.toList();
  }

  /// Full HP Score — all data available (API sources or user entry)
  Future<HpScoreResult> calculateFull({
    required List<String> additivesTags,
    required NutrimentsEntity nutriments,
    int? novaGroup,
    String? ingredientsText,
  }) async {
    // Merge explicit additive tags with E-codes found in text
    final allAdditives = await _mergeAdditives(additivesTags, ingredientsText);

    // A source-supplied group always wins; derivation only fills the gap left
    // by the two thirds of products that arrive without one.
    final effectiveNova =
        novaGroup ??
        NovaDerivation.deriveNovaGroup(
          ingredientsText: ingredientsText,
          additivesTags: additivesTags,
        );

    final chemicalLoad = await _calculateChemicalLoad(allAdditives);
    final riskFactor = _calculateRiskFactor(nutriments);
    final nutriFactor = _calculateNutriFactor(nutriments, effectiveNova);
    final ingredientQualityPenalty = _calculateIngredientQualityPenalty(
      ingredientsText,
      nutriments,
    );

    final rawScore =
        (100 -
                (chemicalLoad * ScoreConstants.chemicalWeight) -
                (riskFactor * ScoreConstants.riskWeight) +
                (nutriFactor * ScoreConstants.nutriWeight) -
                ingredientQualityPenalty)
            .clamp(0.0, 100.0);

    // ── Ultra-processed ceiling ──
    // Nutrition alone cannot rescue an ultra-processed product into "İyi".
    // Sugar-free gum reads as harmless on the panel — no sugar, no fat, no
    // salt — and used to land on gauge 2 on the strength of the things it
    // does not contain.
    final hpScore = effectiveNova == 4
        ? min(rawScore, ScoreConstants.ultraProcessedCeiling)
        : rawScore;

    // ── Critical ingredient blacklist ──
    // If ANY of these are found → instant worst score (10.0 → gauge 5)
    final String t = ingredientsText != null
        ? ScoreConstants.normalizeTurkish(ingredientsText)
        : '';

    final bool hasCriticalIngredients = ScoreConstants.criticalPatterns.any(
      (pattern) => t.contains(pattern),
    );

    final double finalHpScore = hasCriticalIngredients ? 10.0 : hpScore;
    final int finalGaugeLevel = hasCriticalIngredients
        ? 5
        : ScoreConstants.hpToGauge(finalHpScore);

    return HpScoreResult(
      hpScore: finalHpScore,
      chemicalLoad: chemicalLoad,
      riskFactor: riskFactor,
      nutriFactor: nutriFactor,
      isPartial: false,
      gaugeLevel: finalGaugeLevel,
    );
  }

  /// HP Score of a photographed meal.
  ///
  /// The meal model returns totals for the whole portion, while every
  /// reference in [ScoreConstants] is per 100 g. Without the conversion the
  /// score measured how big the plate was rather than what was on it.
  Future<HpScoreResult> calculateMeal({
    required NutrimentsEntity portionNutriments,
    required int portionGrams,
    String? ingredientsText,
  }) => calculateFull(
    additivesTags: const [],
    nutriments: portionGrams > 0
        ? portionNutriments.scaled(100 / portionGrams)
        : portionNutriments,
    ingredientsText: ingredientsText,
  );

  /// Partial HP Score — only chemical load (OCR-only)
  Future<HpScoreResult> calculatePartial({
    required List<String> additivesTags,
  }) async {
    final chemicalLoad = await _calculateChemicalLoad(additivesTags);

    // Partial score: only chemical load component, no risk/nutri
    final hpScore = (100 - (chemicalLoad * ScoreConstants.chemicalWeight))
        .clamp(0.0, 100.0);

    return HpScoreResult(
      hpScore: hpScore,
      chemicalLoad: chemicalLoad,
      riskFactor: null,
      nutriFactor: null,
      isPartial: true,
      gaugeLevel: ScoreConstants.hpToGauge(hpScore),
    );
  }

  /// Merge additive sources into one deduplicated list of normalised E-codes:
  ///   1. Explicit additive tags from the OFF API (e.g. "en:e322")
  ///   2. E-codes written inline in ingredients text (e.g. "(E476)")
  ///   3. Name-based DB lookup — matches Turkish/English additive names found
  ///      in the ingredients text so that products that write "Poligliserol
  ///      Polirisinoleat" instead of "E476" are still detected.
  Future<List<String>> _mergeAdditives(
    List<String> additivesTags,
    String? ingredientsText,
  ) async {
    final codes = <String>{};

    // ── 1. API tags ──────────────────────────────────────────────────
    for (final tag in additivesTags) {
      codes.add(normalizeECode(tag));
    }

    // ── 2. Inline E-codes in text ────────────────────────────────────
    for (final code in extractECodesFromText(ingredientsText)) {
      codes.add(code);
    }

    // ── 3. Name-based lookup ─────────────────────────────────────────
    if (ingredientsText != null && ingredientsText.isNotEmpty) {
      final byName = await _extractAdditivesByName(ingredientsText);
      codes.addAll(byName);
    }

    return codes.toList();
  }

  Future<void> _ensureAdditiveCacheLoaded() async {
    if (_cachedRiskByCode != null && _cachedNameIndex != null) return;
    try {
      final allRows = await _db.select(_db.additives).get();
      // Do not cache empty results: background seeding may not have completed
      // yet on first launch, and tests may insert rows after construction.
      if (allRows.isEmpty) return;

      final riskByCode = <String, int>{};
      final nameIndex = <({String eNumber, List<String> normNames})>[];

      for (final row in allRows) {
        riskByCode[row.eNumber] = row.riskLevel;

        final normNames = <String>[];
        if (row.nameTr != null && row.nameTr!.isNotEmpty) {
          final cleanTr = row.nameTr!.replaceAll(_parenPattern, '').trim();
          if (cleanTr.length >= 6) {
            normNames.add(ScoreConstants.normalizeTurkish(cleanTr));
          }
        }
        final cleanEn = row.nameEn.replaceAll(_parenPattern, '').trim();
        if (cleanEn.length >= 6) {
          normNames.add(ScoreConstants.normalizeTurkish(cleanEn));
        }

        if (normNames.isNotEmpty) {
          nameIndex.add((eNumber: row.eNumber, normNames: normNames));
        }
      }

      _cachedRiskByCode = riskByCode;
      _cachedNameIndex = nameIndex;
    } catch (_) {
      // Leave cache unset so transient DB errors can recover on next call.
    }
  }

  /// Look up additives in the local DB whose Turkish or English name appears
  /// in [ingredientsText].  Uses normalised (ASCII) comparison so that OCR
  /// errors and missing Turkish diacritics don't prevent matching.
  Future<List<String>> _extractAdditivesByName(String ingredientsText) async {
    await _ensureAdditiveCacheLoaded();
    final nameIndex = _cachedNameIndex;
    if (nameIndex == null || nameIndex.isEmpty) return [];

    final normText = ScoreConstants.normalizeTurkish(ingredientsText);
    final found = <String>{};

    for (final entry in nameIndex) {
      for (final normName in entry.normNames) {
        if (normText.contains(normName)) {
          found.add(entry.eNumber);
          break; // Found via this additive, no need to check English name
        }
      }
    }

    return found.toList();
  }

  Future<double> _calculateChemicalLoad(List<String> additivesTags) async {
    if (additivesTags.isEmpty) return 0.0;

    await _ensureAdditiveCacheLoaded();
    final riskByCode = _cachedRiskByCode;

    double totalPenalty = 0.0;

    for (final tag in additivesTags) {
      final eCode = normalizeECode(tag);
      final riskLevel =
          riskByCode?[eCode] ?? 3; // Default moderate if not found
      totalPenalty += ScoreConstants.additivePenalties[riskLevel] ?? 10.0;
    }

    // Normalize to 0-100 scale, cap at 100
    return min(totalPenalty, 100.0);
  }

  double _calculateRiskFactor(NutrimentsEntity n) {
    final sugarRatio =
        min((n.sugars ?? 0) / ScoreConstants.sugarMaxRef, 1.0) * 100;
    final saltRatio = min((n.salt ?? 0) / ScoreConstants.saltMaxRef, 1.0) * 100;
    final satFatRatio =
        min((n.saturatedFat ?? 0) / ScoreConstants.saturatedFatMaxRef, 1.0) *
        100;

    return (sugarRatio * ScoreConstants.sugarWeight) +
        (saltRatio * ScoreConstants.saltWeight) +
        (satFatRatio * ScoreConstants.saturatedFatWeight);
  }

  double _calculateNutriFactor(NutrimentsEntity n, int? novaGroup) {
    final fiberScore =
        min((n.fiber ?? 0) / ScoreConstants.fiberExcellent, 1.0) * 100;
    final proteinScore =
        min((n.proteins ?? 0) / ScoreConstants.proteinExcellent, 1.0) * 100;
    final naturalness =
        ScoreConstants.novaNaturalness[novaGroup] ??
        ScoreConstants.novaUnknownNaturalness;

    return (fiberScore * ScoreConstants.fiberWeight) +
        (proteinScore * ScoreConstants.proteinWeight) +
        (naturalness * ScoreConstants.naturalnessWeight);
  }

  double _calculateIngredientQualityPenalty(
    String? ingredientsText,
    NutrimentsEntity nutriments,
  ) => ingredientQualityPenalty(ingredientsText, nutriments);

  /// Pure, DB-free ingredient-quality penalty. Exposed statically so the
  /// score-breakdown UI can reconstruct the penalty line from a
  /// [ProductEntity] without re-running the full calculator.
  static double ingredientQualityPenalty(
    String? ingredientsText,
    NutrimentsEntity nutriments,
  ) {
    if (ingredientsText == null || ingredientsText.trim().isEmpty) return 0.0;

    final text = ScoreConstants.normalizeTurkish(ingredientsText);
    final hasAddedSugar = ScoreConstants.addedSugarPatterns.any(text.contains);
    final hasRefinedFlour =
        ScoreConstants.refinedFlourPatterns.any(text.contains) ||
        _refinedFlourUnPattern.hasMatch(text);

    var penalty = 0.0;
    if (hasAddedSugar) penalty += ScoreConstants.addedSugarPenalty;
    if (hasRefinedFlour) penalty += ScoreConstants.refinedFlourPenalty;
    if (hasAddedSugar && hasRefinedFlour) {
      penalty += ScoreConstants.refinedCarbComboPenalty;
    }

    // Sweet/fatty treat: added-sugar in ingredients AND nutrition shows
    // it's a sugar/fat-dense product (chocolate spreads, candies, etc.).
    // Olive oil and similar high-satFat-but-no-added-sugar items are
    // untouched because the gate is `hasAddedSugar`.
    if (hasAddedSugar) {
      final sugars = nutriments.sugars ?? 0;
      final satFat = nutriments.saturatedFat ?? 0;
      final isSugarHeavy = sugars >= ScoreConstants.sweetTreatSugarThreshold;
      final isFatHeavy = satFat >= ScoreConstants.sweetTreatSatFatThreshold;
      if (isSugarHeavy || isFatHeavy) {
        penalty += ScoreConstants.sweetTreatPenalty;
      }
    }

    return min(penalty, ScoreConstants.ingredientQualityPenaltyCap);
  }
}
