import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/services/ingredient_change_detector.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/entities/product_entity.dart';
import '../providers/product_snapshot_provider.dart';

/// In-app alert banner shown on Product Detail when a favorited product's
/// formulation changed meaningfully since the user's saved snapshot (Faz D).
///
/// Always displays source + snapshot date and lets the user confirm the new
/// baseline with one tap.
class IngredientChangeBanner extends ConsumerWidget {
  final ProductEntity product;

  const IngredientChangeBanner({super.key, required this.product});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alertAsync = ref.watch(productChangeAlertProvider(product));
    final report = alertAsync.asData?.value;
    if (report == null || !report.hasChanges) return const SizedBox.shrink();

    final colors = context.colors;
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toString();
    final dateStr = DateFormat.yMMMd(locale).format(report.takenAt.toLocal());
    final hasAllergen = report.changes.any(
      (c) => c.type == IngredientChangeType.newAllergen,
    );
    final accent = hasAllergen ? colors.error : colors.warning;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Container(
          color: accent.withValues(alpha: 0.10),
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
                            Icon(
                              Icons.history_edu_rounded,
                              size: 18,
                              color: accent,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                l10n.ingredientChangeTitle,
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                  color: accent,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        for (final change in report.changes.take(3)) ...[
                          Padding(
                            padding: const EdgeInsets.only(bottom: 3),
                            child: Text(
                              '• ${_describe(l10n, locale, change)}',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: colors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 4),
                        Text(
                          l10n.ingredientChangeMeta(dateStr, report.source),
                          style: TextStyle(
                            fontSize: 11,
                            color: colors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton(
                            key: const Key('ingredient_change_ack_btn'),
                            onPressed: () async {
                              await ref
                                  .read(productSnapshotDatasourceProvider)
                                  .saveFromProduct(product);
                              ref.invalidate(
                                productChangeAlertProvider(product),
                              );
                            },
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              backgroundColor: accent.withValues(alpha: 0.16),
                              foregroundColor: accent,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: Text(
                              l10n.ingredientChangeAcknowledge,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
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

  static String _describe(
    AppLocalizations l10n,
    String locale,
    IngredientChange change,
  ) {
    final fmt = NumberFormat('#0.#', locale);
    return switch (change.type) {
      IngredientChangeType.newAllergen => l10n.ingredientChangeNewAllergen(
        change.detail ?? '',
      ),
      IngredientChangeType.sugarIncreased => l10n.ingredientChangeSugarUp(
        fmt.format(change.oldValue ?? 0),
        fmt.format(change.newValue ?? 0),
      ),
      IngredientChangeType.saltIncreased => l10n.ingredientChangeSaltUp(
        fmt.format(change.oldValue ?? 0),
        fmt.format(change.newValue ?? 0),
      ),
      IngredientChangeType.satFatIncreased => l10n.ingredientChangeSatFatUp(
        fmt.format(change.oldValue ?? 0),
        fmt.format(change.newValue ?? 0),
      ),
      IngredientChangeType.newAdditive => l10n.ingredientChangeNewAdditive(
        change.detail ?? '',
      ),
      IngredientChangeType.ingredientsChanged =>
        l10n.ingredientChangeTextChanged,
    };
  }
}
