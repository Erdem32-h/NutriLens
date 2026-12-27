import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../config/router/route_names.dart';
import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_tap_card.dart';
import '../../../../core/widgets/cozy_tile.dart';
import '../../../activity/presentation/providers/activity_provider.dart';
import '../../../meals/presentation/providers/meal_provider.dart';

/// Today's intake next to what the phone says was burned. No target and no
/// budget arithmetic here: burned calories are information only.
class FeedSummaryStrip extends ConsumerWidget {
  const FeedSummaryStrip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final number = NumberFormat.decimalPattern(
      Localizations.localeOf(context).toLanguageTag(),
    );
    String kcal(num? value) =>
        value == null ? '–' : l10n.feedKcal(number.format(value.round()));

    final eaten = ref.watch(todayCalorieTotalProvider).value;
    final connected = ref.watch(activityConnectedProvider);
    final activity = ref.watch(todayActivityProvider).value;

    final cells = IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _Cell(
              label: l10n.feedEaten,
              value: kcal(eaten),
              onTap: () => context.pushNamed(RouteNames.mealLog),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: connected
                ? _Cell(
                    label: l10n.feedBurned,
                    value: kcal(activity?.activeCaloriesKcal),
                    onTap: () => context.pushNamed(RouteNames.mealLog),
                  )
                : _Cell(
                    key: const ValueKey('activity-connect-btn'),
                    label: l10n.feedBurned,
                    value: l10n.activityConnectCta,
                    onTap: () => _connect(context, ref),
                  ),
          ),
        ],
      ),
    );
    if (connected) return cells;

    // Say what "connect" reads before the system permission sheet opens.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        cells,
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 6, 4, 0),
          child: Text(
            l10n.activityConnectBody,
            style: TextStyle(fontSize: 11, color: context.colors.textMuted),
          ),
        ),
      ],
    );
  }

  Future<void> _connect(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final failed = context.l10n.activityConnectFailed;
    final ok = await ref.read(activityControllerProvider).connect();
    if (!ok) messenger.showSnackBar(SnackBar(content: Text(failed)));
  }
}

class _Cell extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onTap;

  const _Cell({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppTapCard(
      onTap: onTap,
      semanticLabel: '$label $value',
      borderRadius: BorderRadius.circular(24),
      decoration: cozyCardDecoration(context),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(color: colors.textMuted, fontSize: 12),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: TextStyle(
                color: colors.textPrimary,
                fontWeight: FontWeight.w800,
                fontSize: 17,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
