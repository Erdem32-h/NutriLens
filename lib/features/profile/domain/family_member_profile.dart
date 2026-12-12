import '../../../core/services/personal_fit_calculator.dart';
import '../../product/domain/entities/nutriments_entity.dart';

/// An additional adult family member profile evaluated alongside the primary
/// user's profile on Product Detail (P3 — Family Food v1).
///
/// Child nutrition scoring requires age-specific specialist validation and is
/// intentionally not modeled here.
class FamilyMemberProfile {
  final String id;
  final String name;
  final List<String> allergens;
  final List<String> diets;
  final Set<FitCriterion> priorities;

  const FamilyMemberProfile({
    required this.id,
    required this.name,
    this.allergens = const [],
    this.diets = const [],
    this.priorities = const {},
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'allergens': allergens,
    'diets': diets,
    'priorities': priorities.map((c) => c.name).toList(),
  };

  factory FamilyMemberProfile.fromJson(Map<String, dynamic> json) {
    final rawPriorities = (json['priorities'] as List? ?? const [])
        .map((e) => e.toString())
        .toSet();
    final priorities = {
      for (final c in FitCriterion.values)
        if (rawPriorities.contains(c.name)) c,
    };
    return FamilyMemberProfile(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      allergens: (json['allergens'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
      diets: (json['diets'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
      priorities: priorities,
    );
  }
}

class FamilyMemberConflict {
  final String memberName;
  final List<FitReason> reasons;

  const FamilyMemberConflict({required this.memberName, required this.reasons});
}

class FamilyFitEvaluation {
  final int compatibleCount;
  final int totalCount;
  final List<FamilyMemberConflict> conflicts;

  const FamilyFitEvaluation({
    required this.compatibleCount,
    required this.totalCount,
    required this.conflicts,
  });

  bool get allCompatible => conflicts.isEmpty;

  /// Evaluates the primary user + all [members] against one product.
  static FamilyFitEvaluation evaluate({
    required String primaryName,
    required PersonalFit primaryFit,
    required List<FamilyMemberProfile> members,
    required NutrimentsEntity per100g,
    String? ingredientsText,
    List<String> additivesTags = const [],
    bool isBeverage = false,
  }) {
    final conflicts = <FamilyMemberConflict>[];
    var compatible = 0;

    if (primaryFit.level == FitLevel.notSuitable) {
      conflicts.add(
        FamilyMemberConflict(
          memberName: primaryName,
          reasons: primaryFit.reasons,
        ),
      );
    } else {
      compatible++;
    }

    for (final m in members) {
      final fit = PersonalFitCalculator.evaluate(
        per100g: per100g,
        priorities: m.priorities,
        ingredientsText: ingredientsText,
        additivesTags: additivesTags,
        isBeverage: isBeverage,
        activeAllergens: m.allergens,
        activeDiets: m.diets,
      );
      if (fit.level == FitLevel.notSuitable) {
        conflicts.add(
          FamilyMemberConflict(memberName: m.name, reasons: fit.reasons),
        );
      } else {
        compatible++;
      }
    }

    return FamilyFitEvaluation(
      compatibleCount: compatible,
      totalCount: 1 + members.length,
      conflicts: conflicts,
    );
  }
}
