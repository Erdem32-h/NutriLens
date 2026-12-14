import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/product_categories.dart';
import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/services/personal_fit_calculator.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../product/domain/entities/product_entity.dart';
import '../../domain/family_member_profile.dart';
import '../providers/family_profiles_provider.dart';
import '../providers/health_filters_provider.dart';
import '../providers/personal_priorities_provider.dart';
import 'personal_fit_section.dart';

/// Compact family suitability card shown on Product Detail when the user has
/// added at least one additional adult family profile (P3 — Family Food v1).
class FamilyFitBanner extends ConsumerWidget {
  final ProductEntity product;

  const FamilyFitBanner({super.key, required this.product});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final members = ref.watch(familyProfilesProvider);
    if (members.isEmpty) return const SizedBox.shrink();

    final l10n = context.l10n;
    final colors = context.colors;
    final priorities = ref.watch(personalPrioritiesProvider);
    final thresholds = ref.watch(personalThresholdsProvider);
    final filters = ref.watch(healthFiltersProvider);
    final isBeverage = ProductCategories.beverages.contains(product.category);

    final primaryFit = PersonalFitCalculator.evaluate(
      per100g: product.nutriments,
      priorities: priorities,
      ingredientsText: product.ingredientsText,
      additivesTags: product.additivesTags,
      isBeverage: isBeverage,
      activeAllergens: filters.allergens,
      activeDiets: filters.diets,
      activeOils: filters.oils,
      activeChemicals: filters.chemicals,
      thresholds: thresholds,
    );

    final eval = FamilyFitEvaluation.evaluate(
      primaryName: l10n.familyPrimaryProfileName,
      primaryFit: primaryFit,
      members: members,
      per100g: product.nutriments,
      ingredientsText: product.ingredientsText,
      additivesTags: product.additivesTags,
      isBeverage: isBeverage,
    );

    final accent = eval.allCompatible ? colors.success : colors.error;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Container(
          color: colors.surfaceCard,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 4, color: accent),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.groups_rounded, size: 18, color: accent),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                l10n.familyFitSummary(
                                  eval.compatibleCount,
                                  eval.totalCount,
                                ),
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: accent,
                                ),
                              ),
                            ),
                          ],
                        ),
                        for (final c in eval.conflicts) ...[
                          const SizedBox(height: 4),
                          Text(
                            '• ${c.memberName}: ${c.reasons.map((r) => fitConflictText(l10n, r.filterNameKey ?? '')).join(', ')}',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
