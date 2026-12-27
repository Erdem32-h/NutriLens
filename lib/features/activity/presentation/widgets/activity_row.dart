import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../providers/activity_provider.dart';

/// Günlük adım ve yakılan aktif kalori (salt okuma, cihaz içi).
///
/// Yakılan kalori günlük yemek bütçesine **eklenmez** — yalnızca bilgi
/// amaçlıdır (2026-12-13 ürün kararı).
class ActivityRow extends ConsumerWidget {
  const ActivityRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(activityConnectedProvider)) return const _ConnectRow();

    final colors = context.colors;
    final l10n = context.l10n;
    final muted = TextStyle(fontSize: 12.5, color: colors.textMuted);
    final number = NumberFormat.decimalPattern(
      Localizations.localeOf(context).toLanguageTag(),
    );
    final noData = Text(l10n.activityNoData, style: muted);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.directions_walk_rounded, color: colors.cozy.sky.ink),
            const SizedBox(width: 12),
            Expanded(
              child: ref
                  .watch(todayActivityProvider)
                  .when(
                    loading: () => Text('–', style: muted),
                    error: (_, _) => noData,
                    data: (data) => data == null
                        ? noData
                        : Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: _Metric(
                                  label: l10n.activityStepsLabel,
                                  value: switch (data.steps) {
                                    final steps? => number.format(steps),
                                    null => '–',
                                  },
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _Metric(
                                  label: l10n.activityBurnedLabel,
                                  value: switch (data.activeCaloriesKcal) {
                                    final kcal? => l10n.feedKcal(
                                      number.format(kcal),
                                    ),
                                    null => '–',
                                  },
                                ),
                              ),
                            ],
                          ),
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
                PopupMenuItem(
                  value: () =>
                      ref.read(activityControllerProvider).disconnect(),
                  child: Text(l10n.activityDisconnect),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          l10n.activityNotAddedNote,
          style: TextStyle(fontSize: 11, color: colors.textMuted),
        ),
      ],
    );
  }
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

class _ConnectRow extends ConsumerWidget {
  const _ConnectRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final l10n = context.l10n;
    return Row(
      children: [
        Icon(Icons.directions_walk_rounded, color: colors.cozy.sky.ink),
        const SizedBox(width: 12),
        // Says what "connect" reads before the system permission sheet opens.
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
          onPressed: () async {
            final messenger = ScaffoldMessenger.of(context);
            final ok = await ref.read(activityControllerProvider).connect();
            if (!ok) {
              messenger.showSnackBar(
                SnackBar(content: Text(l10n.activityConnectFailed)),
              );
            }
          },
          child: Text(l10n.activityConnectCta),
        ),
      ],
    );
  }
}
