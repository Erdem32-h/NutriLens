import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../meals/presentation/meal_display.dart';
import '../../domain/health_data.dart';
import '../../domain/health_rules.dart';
import '../health_display.dart';
import '../providers/activity_provider.dart';
import 'health_access_sheet.dart';

/// Bugünün cihazdan okunan hareketi (salt okuma, cihaz içi).
///
/// Yakılan kalori günlük yemek bütçesine **eklenmez** — yalnızca bilgi
/// amaçlıdır (2026-12-13 ürün kararı).
class ActivityRow extends ConsumerWidget {
  const ActivityRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(activityConnectedProvider)) return const HealthConnectRow();

    final colors = context.colors;
    final l10n = context.l10n;
    final muted = TextStyle(fontSize: 12.5, color: colors.textMuted);
    final number = NumberFormat.decimalPattern(
      Localizations.localeOf(context).toLanguageTag(),
    );
    final noData = Text(l10n.activityNoData, style: muted);
    final upgrade = ref.watch(healthUpgradeProvider);
    final canAdd =
        upgrade.outdated ||
        (ref.watch(healthMissingAccessProvider).value ?? false);
    final now = ref.watch(activityClockProvider)();
    final today = dayOf(now);
    final body = _bodyMetrics(
      context,
      ref.watch(recentHealthProvider).value,
      now,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.directions_walk_rounded, color: colors.cozy.sky.ink),
            const SizedBox(width: 12),
            Expanded(
              child: ref
                  .watch(recentHealthProvider)
                  .when(
                    loading: () => Text('–', style: muted),
                    error: (_, _) => noData,
                    data: (health) {
                      final steps = health?.valuesOf(HealthMetric.steps)[today];
                      final kcal = health?.valuesOf(
                        HealthMetric.activeKcal,
                      )[today];
                      if (steps == null && kcal == null) return noData;
                      return _MetricPair(
                        _Metric(
                          label: l10n.activityStepsLabel,
                          value: steps == null
                              ? '–'
                              : number.format(steps.round()),
                        ),
                        _Metric(
                          label: l10n.activityBurnedLabel,
                          value: kcal == null
                              ? '–'
                              : l10n.feedKcal(number.format(kcal.round())),
                        ),
                      );
                    },
                  ),
            ),
            PopupMenuButton<VoidCallback>(
              key: const ValueKey('activity-menu'),
              padding: EdgeInsets.zero,
              icon: Icon(Icons.more_horiz_rounded, color: colors.textMuted),
              onSelected: (action) => action(),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: () => ref.read(activityControllerProvider).refresh(),
                  child: Text(l10n.activityRefresh),
                ),
                if (canAdd)
                  PopupMenuItem(
                    value: () =>
                        askForHealthAccess(context, ref, connected: true),
                    child: Text(l10n.healthAddMore),
                  ),
                PopupMenuItem(
                  value: () =>
                      ref.read(activityControllerProvider).disconnect(),
                  child: Text(l10n.activityDisconnect),
                ),
              ],
            ),
          ],
        ),
        if (body.isNotEmpty)
          Padding(
            // In line with the steps above, between their icon and the menu.
            padding: const EdgeInsetsDirectional.only(
              start: 36,
              top: 8,
              end: kMinInteractiveDimension,
            ),
            child: body.length == 1
                ? body.single
                : _MetricPair(body.first, body.last),
          ),
        const SizedBox(height: 6),
        Text(
          l10n.activityNotAddedNote,
          style: TextStyle(fontSize: 11, color: colors.textMuted),
        ),
        if (upgrade.offer) const _UpgradeOffer(),
      ],
    );
  }

  /// Last night's sleep and the resting heart rate, those that exist.
  static List<Widget> _bodyMetrics(
    BuildContext context,
    RecentHealth? health,
    DateTime now,
  ) {
    if (health == null) return const [];
    final l10n = context.l10n;
    final today = dayOf(now);
    final sleep = health.valuesOf(HealthMetric.sleep)[today];
    final pulse = recentRestingHeartRate(
      health.valuesOf(HealthMetric.restingHeartRate),
      now,
    );
    return [
      if (sleep != null)
        _Metric(
          label: l10n.healthSleepLabel,
          value: formatHealthDuration(l10n, Duration(minutes: sleep.round())),
        ),
      if (pulse != null)
        _Metric(
          label: pulse.day == today
              ? l10n.healthRestingLabel
              : '${l10n.healthRestingLabel} · '
                    '${dayLabel(context, pulse.day, now: now)}',
          value: l10n.healthBpm('${pulse.value.round()}'),
        ),
    ];
  }
}

/// Shown once to those who connected when only movement was read.
class _UpgradeOffer extends ConsumerWidget {
  const _UpgradeOffer();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          Icon(Icons.bedtime_outlined, color: colors.cozy.lilac.ink),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              l10n.healthOffer,
              style: TextStyle(fontSize: 12.5, color: colors.textSecondary),
            ),
          ),
          TextButton(
            key: const ValueKey('health-offer-add'),
            onPressed: () => askForHealthAccess(context, ref, connected: true),
            child: Text(l10n.weightAdd),
          ),
          IconButton(
            key: const ValueKey('health-offer-dismiss'),
            tooltip: l10n.metricsCloseTooltip,
            visualDensity: VisualDensity.compact,
            icon: Icon(Icons.close_rounded, size: 20, color: colors.textMuted),
            onPressed: () =>
                ref.read(activityControllerProvider).dismissOffer(),
          ),
        ],
      ),
    );
  }
}

class _MetricPair extends StatelessWidget {
  final Widget first;
  final Widget second;

  const _MetricPair(this.first, this.second);

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(child: first),
      const SizedBox(width: 8),
      Expanded(child: second),
    ],
  );
}

class _Metric extends StatelessWidget {
  final String label;
  final String value;

  const _Metric({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: colors.textPrimary,
          ),
        ),
        Text(label, style: TextStyle(fontSize: 11, color: colors.textMuted)),
      ],
    );
  }
}

/// Offers the connection to someone who hasn't made it.
class HealthConnectRow extends ConsumerWidget {
  const HealthConnectRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final l10n = context.l10n;
    return Row(
      children: [
        Icon(Icons.directions_walk_rounded, color: colors.cozy.sky.ink),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            l10n.activityConnectBody,
            style: TextStyle(fontSize: 12.5, color: colors.textMuted),
          ),
        ),
        const SizedBox(width: 8),
        FilledButton.tonal(
          key: const ValueKey('activity-connect-btn'),
          style: FilledButton.styleFrom(
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.symmetric(horizontal: 14),
          ),
          onPressed: () => askForHealthAccess(context, ref, connected: false),
          child: Text(l10n.activityConnectCta),
        ),
      ],
    );
  }
}
