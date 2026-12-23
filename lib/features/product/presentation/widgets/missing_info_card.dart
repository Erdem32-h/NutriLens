import 'package:flutter/material.dart';

import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/product_entity.dart';

/// Says which facts a product record lacks and what the page therefore cannot
/// tell, so that a gap is never mistaken for good news. Hidden when the
/// record is complete.
class MissingInfoCard extends StatelessWidget {
  final ProductEntity product;
  final VoidCallback onComplete;

  const MissingInfoCard({
    super.key,
    required this.product,
    required this.onComplete,
  });

  @override
  Widget build(BuildContext context) {
    if (product.hasEssentialData) return const SizedBox.shrink();

    final colors = context.colors;
    final l10n = context.l10n;
    final hasEnergy = product.nutriments.energyKcal != null;
    final missing = [
      if (!product.hasName) l10n.productName,
      if (!product.hasBrand) l10n.brandName,
      if (!product.hasIngredients) l10n.ingredientsTextLabel,
      if (!hasEnergy) l10n.energyValue,
    ];
    final notes = [
      if (product.calculatedHpScore == null) l10n.productMissingScoreNote,
      if (!product.hasIngredients) l10n.productMissingIngredientsNote,
      if (!hasEnergy) l10n.productMissingEnergyNote,
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
        decoration: BoxDecoration(
          color: colors.warning.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: colors.warning.withValues(alpha: 0.35)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 20,
                  color: colors.warning,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.productMissingTitle(missing.join(', ')),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: colors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            for (final note in notes) ...[
              const SizedBox(height: 6),
              Text(
                note,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.35,
                  color: colors.textSecondary,
                ),
              ),
            ],
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: onComplete,
                child: Text(l10n.productCompleteInfo),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
