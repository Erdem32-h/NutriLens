import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../config/router/route_names.dart';
import '../../../../core/analytics/analytics_event.dart';
import '../../../../core/analytics/analytics_provider.dart';
import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/services/personal_fit_calculator.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../product/domain/entities/nutriments_entity.dart';
import '../providers/health_filters_provider.dart';
import '../providers/personal_priorities_provider.dart';
import '../screens/personal_priorities_screen.dart';
import 'filter_selection_view.dart';

/// Where the card is shown; sent with its analytics events.
enum PersonalFitSurface { product, meal }

/// "For you" card: the personal fit of a product or meal, shown beside —
/// never instead of — the HP Score.
///
/// * No priorities and no filters → a one-line prompt to pick priorities.
/// * Nothing could be evaluated (missing data) → hidden.
/// * Otherwise level + score + at most two reasons, worst first. Hard
///   conflicts (allergen, diet…) are always listed in full.
///
/// Logs `personal_fit_shown` once per mounted card, the first time it shows
/// something; later rebuilds (e.g. priorities changed) do not log again.
class PersonalFitSection extends ConsumerStatefulWidget {
  final PersonalFitSurface surface;

  /// Nutrition per 100 g / 100 ml. Meals must normalize their portion first.
  final NutrimentsEntity per100g;
  final String? ingredientsText;
  final List<String> additivesTags;
  final bool isBeverage;

  /// Criteria the caller cannot judge honestly (e.g. additives for an AI
  /// meal estimate, which never reports E-codes).
  final Set<FitCriterion> excludedCriteria;

  const PersonalFitSection({
    super.key,
    required this.surface,
    required this.per100g,
    this.ingredientsText,
    this.additivesTags = const [],
    this.isBeverage = false,
    this.excludedCriteria = const {},
  });

  @override
  ConsumerState<PersonalFitSection> createState() => _PersonalFitSectionState();
}

class _PersonalFitSectionState extends ConsumerState<PersonalFitSection> {
  bool _shownLogged = false;

  @override
  Widget build(BuildContext context) {
    final priorities = ref.watch(personalPrioritiesProvider);
    final thresholds = ref.watch(personalThresholdsProvider);
    final filters = ref.watch(healthFiltersProvider);
    final hasFilters =
        filters.allergens.isNotEmpty ||
        filters.diets.isNotEmpty ||
        filters.oils.isNotEmpty ||
        filters.chemicals.isNotEmpty;

    if (priorities.isEmpty && !hasFilters) {
      _logShownOnce('prompt');
      return _PickPrioritiesPrompt(
        onTap: () {
          ref
              .read(analyticsServiceProvider)
              .track(
                FunnelEvents.prioritiesCtaTapped,
                props: {'surface': widget.surface.name},
              );
          context.pushNamed(RouteNames.personalPriorities);
        },
      );
    }

    final fit = PersonalFitCalculator.evaluate(
      per100g: widget.per100g,
      priorities: priorities.difference(widget.excludedCriteria),
      ingredientsText: widget.ingredientsText,
      additivesTags: widget.additivesTags,
      isBeverage: widget.isBeverage,
      activeAllergens: filters.allergens,
      activeDiets: filters.diets,
      activeOils: filters.oils,
      activeChemicals: filters.chemicals,
      thresholds: thresholds,
    );
    if (fit.level == FitLevel.unknown) return const SizedBox.shrink();
    _logShownOnce(fit.level.name);
    return _FitCard(fit: fit);
  }

  /// Deferred to after the frame: tracking is a side effect and build may
  /// run several times before anything is on screen.
  void _logShownOnce(String level) {
    if (_shownLogged) return;
    _shownLogged = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref
          .read(analyticsServiceProvider)
          .track(
            FunnelEvents.personalFitShown,
            props: {'level': level, 'surface': widget.surface.name},
          );
    });
  }
}

/// One-line text of a hard conflict. Vegan / vegetarian / halal name what the
/// user wants, not what the product contains, so "Contains: Vegan" would say
/// the opposite of what is meant.
String fitConflictText(AppLocalizations l10n, String filterNameKey) {
  final name = filterOptionName(l10n, filterNameKey);
  return switch (filterNameKey) {
    'filterVegan' ||
    'filterVegetarian' ||
    'filterHalal' => l10n.personalFitNotCompatible(name),
    _ => l10n.personalFitContains(name),
  };
}

class _PickPrioritiesPrompt extends StatelessWidget {
  final VoidCallback onTap;

  const _PickPrioritiesPrompt({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
      child: Material(
        color: colors.surfaceCard,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Icon(Icons.tune_rounded, size: 18, color: colors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    context.l10n.personalFitCta,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: colors.textSecondary,
                    ),
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: colors.textMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FitCard extends StatelessWidget {
  final PersonalFit fit;

  const _FitCard({required this.fit});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final (label, accent) = switch (fit.level) {
      FitLevel.good => (l10n.personalFitGood, colors.success),
      FitLevel.caution => (l10n.personalFitCaution, colors.warning),
      _ => (l10n.personalFitNotSuitable, colors.error),
    };
    final shown = _reasonsToShow(fit.reasons);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Container(
          color: colors.surfaceCard,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 4, color: accent),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.personalFitTitle,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: colors.textMuted,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                label,
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: accent,
                                ),
                              ),
                            ),
                            if (fit.score != null)
                              Text(
                                '${fit.score}/100',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: colors.textPrimary,
                                ),
                              ),
                          ],
                        ),
                        for (final r in shown) ...[
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Icon(
                                Icons.circle,
                                size: 8,
                                color: _signalColor(colors, r),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _reasonText(context, l10n, r),
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: colors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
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

  /// At most two; greens only when nothing is wrong. Hard conflicts are
  /// safety information and are never cut.
  static List<FitReason> _reasonsToShow(List<FitReason> reasons) {
    if (reasons.any((r) => r.criterion == null)) return reasons;
    final problems = reasons.where((r) => r.signal != FitSignal.green);
    return (problems.isNotEmpty ? problems : reasons).take(2).toList();
  }

  static Color _signalColor(AppColorsExtension colors, FitReason r) =>
      switch (r.signal) {
        FitSignal.red => colors.error,
        FitSignal.amber => colors.warning,
        FitSignal.green => colors.success,
      };

  static String _reasonText(
    BuildContext context,
    AppLocalizations l10n,
    FitReason r,
  ) {
    final criterion = r.criterion;
    if (criterion == null) {
      return fitConflictText(l10n, r.filterNameKey ?? '');
    }
    if (criterion == FitCriterion.avoidAdditives) {
      final count = r.value?.round() ?? 0;
      return count > 0
          ? l10n.personalFitAdditivesFound(count)
          : l10n.personalFitNoAdditives;
    }
    final locale = Localizations.localeOf(context).toString();
    return l10n.personalFitReasonGrams(
      priorityTexts(l10n, criterion).$1,
      NumberFormat('#0.#', locale).format(r.value ?? 0),
    );
  }
}
