import 'package:equatable/equatable.dart';

import '../../../../core/constants/score_constants.dart';
import 'nutriments_entity.dart';

class ProductEntity extends Equatable {
  final String barcode;
  final String? productName;
  final String? brands;
  final String? imageUrl;
  final String? ingredientsText;
  final List<String> allergensTags;
  final List<String> additivesTags;
  final int? novaGroup;
  final String? nutriscoreGrade;
  final NutrimentsEntity nutriments;
  final List<String> categoriesTags;
  final List<String> countriesTags;
  final String? category;
  final double? hpScore;
  final double? hpChemicalLoad;
  final double? hpRiskFactor;
  final double? hpNutriFactor;
  final int hpScoreVersion;
  final bool isCommunity;

  const ProductEntity({
    required this.barcode,
    this.productName,
    this.brands,
    this.imageUrl,
    this.ingredientsText,
    this.allergensTags = const [],
    this.additivesTags = const [],
    this.novaGroup,
    this.nutriscoreGrade,
    this.nutriments = const NutrimentsEntity(),
    this.categoriesTags = const [],
    this.countriesTags = const [],
    this.category,
    this.hpScore,
    this.hpChemicalLoad,
    this.hpRiskFactor,
    this.hpNutriFactor,
    this.hpScoreVersion = ScoreConstants.hpScoreAlgorithmVersion,
    this.isCommunity = false,
  });

  ProductEntity copyWith({
    String? barcode,
    String? productName,
    String? brands,
    String? imageUrl,
    String? ingredientsText,
    List<String>? allergensTags,
    List<String>? additivesTags,
    int? novaGroup,
    String? nutriscoreGrade,
    NutrimentsEntity? nutriments,
    List<String>? categoriesTags,
    List<String>? countriesTags,
    String? category,
    double? hpScore,
    double? hpChemicalLoad,
    double? hpRiskFactor,
    double? hpNutriFactor,
    int? hpScoreVersion,
    bool? isCommunity,
  }) {
    return ProductEntity(
      barcode: barcode ?? this.barcode,
      productName: productName ?? this.productName,
      brands: brands ?? this.brands,
      imageUrl: imageUrl ?? this.imageUrl,
      ingredientsText: ingredientsText ?? this.ingredientsText,
      allergensTags: allergensTags ?? this.allergensTags,
      additivesTags: additivesTags ?? this.additivesTags,
      novaGroup: novaGroup ?? this.novaGroup,
      nutriscoreGrade: nutriscoreGrade ?? this.nutriscoreGrade,
      nutriments: nutriments ?? this.nutriments,
      categoriesTags: categoriesTags ?? this.categoriesTags,
      countriesTags: countriesTags ?? this.countriesTags,
      category: category ?? this.category,
      hpScore: hpScore ?? this.hpScore,
      hpChemicalLoad: hpChemicalLoad ?? this.hpChemicalLoad,
      hpRiskFactor: hpRiskFactor ?? this.hpRiskFactor,
      hpNutriFactor: hpNutriFactor ?? this.hpNutriFactor,
      hpScoreVersion: hpScoreVersion ?? this.hpScoreVersion,
      isCommunity: isCommunity ?? this.isCommunity,
    );
  }

  /// The same product without its health score and score components.
  ProductEntity withoutScore() => ProductEntity(
    barcode: barcode,
    productName: productName,
    brands: brands,
    imageUrl: imageUrl,
    ingredientsText: ingredientsText,
    allergensTags: allergensTags,
    additivesTags: additivesTags,
    novaGroup: novaGroup,
    nutriscoreGrade: nutriscoreGrade,
    nutriments: nutriments,
    categoriesTags: categoriesTags,
    countriesTags: countriesTags,
    category: category,
    isCommunity: isCommunity,
  );

  static bool _filled(String? text) => text != null && text.trim().isNotEmpty;

  bool get hasName => _filled(productName);
  bool get hasBrand => _filled(brands);
  bool get hasIngredients => _filled(ingredientsText);

  /// Whether the additives are known, including known to be none. Without an
  /// ingredient list an empty [additivesTags] only means nobody looked.
  bool get additivesKnown => hasIngredients || additivesTags.isNotEmpty;

  /// The health score weighs the ingredients and the nutrition facts; with
  /// either one missing it would only reward what is not known.
  bool get canBeScored => hasIngredients && nutriments.energyKcal != null;

  /// Whether there is anything to tell about the product at all.
  bool get hasDisplayableData =>
      hasName || hasIngredients || nutriments.energyKcal != null;

  /// Returns true if nothing important is missing from the product record.
  /// Required: productName, brands, ingredientsText, and energyKcal.
  bool get hasEssentialData => hasName && hasBrand && canBeScored;

  // Returns the cached hpScore, overriding it dynamically if the item contains critical ingredients
  double? get calculatedHpScore {
    if (ingredientsText == null) return hpScore;

    final t = ScoreConstants.normalizeTurkish(ingredientsText!);
    final bool hasCriticalIngredients = ScoreConstants.criticalPatterns.any(
      (pattern) => t.contains(pattern),
    );

    if (hasCriticalIngredients) return 10.0;
    return hpScore;
  }

  @override
  List<Object?> get props => [
    barcode,
    productName,
    brands,
    imageUrl,
    ingredientsText,
    allergensTags,
    additivesTags,
    novaGroup,
    nutriscoreGrade,
    nutriments,
    categoriesTags,
    countriesTags,
    category,
    hpScore,
    hpChemicalLoad,
    hpRiskFactor,
    hpNutriFactor,
    hpScoreVersion,
    isCommunity,
  ];
}
