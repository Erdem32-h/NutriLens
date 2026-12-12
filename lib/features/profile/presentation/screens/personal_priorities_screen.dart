import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/analytics/analytics_event.dart';
import '../../../../core/analytics/analytics_provider.dart';
import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/providers/monetization_provider.dart';
import '../../../../core/services/personal_fit_calculator.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/cozy_header.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../providers/personal_priorities_provider.dart';
import '../widgets/filter_selection_view.dart';

/// "My Priorities": the nutrition criteria the personal fit card rates a
/// product against. Selecting here never changes the HP Score.
class PersonalPrioritiesScreen extends ConsumerWidget {
  const PersonalPrioritiesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final selected = ref.watch(personalPrioritiesProvider);
    final tint = context.colors.cozy.mint;

    return Scaffold(
      backgroundColor: context.colors.background,
      body: Column(
        children: [
          CozyHeader(
            title: l10n.personalPriorities,
            subtitle: l10n.personalPrioritiesSubtitle,
            tint: tint,
            onBack: () =>
                context.canPop() ? context.pop() : context.go('/profile'),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              itemCount: FitCriterion.values.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final criterion = FitCriterion.values[index];
                final (title, desc) = priorityTexts(l10n, criterion);
                return FilterTile(
                  title: title,
                  subtitle: desc,
                  isSelected: selected.contains(criterion),
                  tint: tint,
                  onTap: () => _toggle(context, ref, criterion),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

const int _kFreePriorityLimit = 2;

void _toggle(BuildContext context, WidgetRef ref, FitCriterion criterion) {
  final current = ref.read(personalPrioritiesProvider);
  final adding = !current.contains(criterion);
  if (adding &&
      current.length >= _kFreePriorityLimit &&
      !ref.read(isPremiumProvider)) {
    GoRouter.maybeOf(context)?.push('/paywall');
    return;
  }
  ref.read(personalPrioritiesProvider.notifier).toggle(criterion);
  final now = ref.read(personalPrioritiesProvider);
  ref
      .read(analyticsServiceProvider)
      .track(
        FunnelEvents.prioritiesSet,
        props: {
          'criterion': criterion.name,
          'selected': now.contains(criterion),
          'count': now.length,
        },
      );
}

/// Localized (title, description) of a nutrition priority.
(String, String) priorityTexts(AppLocalizations l10n, FitCriterion c) =>
    switch (c) {
      FitCriterion.lowSugar => (
        l10n.priorityLowSugar,
        l10n.priorityLowSugarDesc,
      ),
      FitCriterion.lowSalt => (l10n.priorityLowSalt, l10n.priorityLowSaltDesc),
      FitCriterion.lowSatFat => (
        l10n.priorityLowSatFat,
        l10n.priorityLowSatFatDesc,
      ),
      FitCriterion.highFiber => (
        l10n.priorityHighFiber,
        l10n.priorityHighFiberDesc,
      ),
      FitCriterion.highProtein => (
        l10n.priorityHighProtein,
        l10n.priorityHighProteinDesc,
      ),
      FitCriterion.avoidAdditives => (
        l10n.priorityAvoidAdditives,
        l10n.priorityAvoidAdditivesDesc,
      ),
    };
