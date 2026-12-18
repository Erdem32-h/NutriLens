import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/cozy_tile.dart';
import '../providers/activity_provider.dart';

/// Günlük adım ve yakılan aktif kalori kartı (salt okuma, cihaz içi).
///
/// Yakılan kalori günlük yemek bütçesine **eklenmez** — yalnızca bilgi
/// amaçlıdır (2026-12-13 ürün kararı).
class ActivityCard extends ConsumerWidget {
  const ActivityCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final connected = ref.watch(activityConnectedProvider);
    if (!connected) {
      return const _ConnectCard();
    }

    final colors = context.colors;
    final l10n = context.l10n;
    final tint = colors.cozy.sky;
    final activityAsync = ref.watch(todayActivityProvider);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final intFmt = NumberFormat.decimalPattern(locale);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: cozyCardDecoration(context).copyWith(color: tint.surface),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.directions_walk_rounded, color: tint.ink),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.activityTitle,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: colors.textPrimary,
                  ),
                ),
              ),
              IconButton(
                key: const ValueKey('activity-refresh'),
                tooltip: l10n.activityRefresh,
                visualDensity: VisualDensity.compact,
                icon: Icon(Icons.refresh_rounded, size: 20, color: tint.ink),
                onPressed: () => ref.read(activityControllerProvider).refresh(),
              ),
              PopupMenuButton<String>(
                padding: EdgeInsets.zero,
                icon: Icon(Icons.more_horiz_rounded, color: tint.ink),
                onSelected: (value) async {
                  if (value == 'disconnect') {
                    await ref.read(activityControllerProvider).disconnect();
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'disconnect',
                    child: Text(l10n.activityDisconnect),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          activityAsync.when(
            loading: () => Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: tint.ink,
                ),
              ),
            ),
            error: (_, _) => Text(
              l10n.activityNoData,
              style: TextStyle(fontSize: 12.5, color: colors.cozy.bodyOnTint),
            ),
            data: (data) {
              if (data == null) {
                return Text(
                  l10n.activityNoData,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: colors.cozy.bodyOnTint,
                  ),
                );
              }
              return Row(
                children: [
                  Expanded(
                    child: _MetricPill(
                      label: l10n.activityStepsLabel,
                      value: switch (data.steps) {
                        final steps? => intFmt.format(steps),
                        null => '–',
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _MetricPill(
                      label: l10n.activityBurnedLabel,
                      value: switch (data.activeCaloriesKcal) {
                        final kcal? => '${intFmt.format(kcal)} kcal',
                        null => '–',
                      },
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 8),
          Text(
            l10n.activityNotAddedNote,
            style: TextStyle(fontSize: 11.5, color: colors.cozy.bodyOnTint),
          ),
        ],
      ),
    );
  }
}

class _MetricPill extends StatelessWidget {
  final String label;
  final String value;

  const _MetricPill({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: colors.surfaceCard.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 11, color: colors.textMuted)),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: colors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ConnectCard extends ConsumerWidget {
  const _ConnectCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final l10n = context.l10n;
    final tint = colors.cozy.sky;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: cozyCardDecoration(context).copyWith(color: tint.surface),
      child: Row(
        children: [
          Icon(Icons.directions_walk_rounded, color: tint.ink),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.activityTitle,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.activityConnectBody,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: colors.cozy.bodyOnTint,
                  ),
                ),
              ],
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
              final ok = await ref.read(activityControllerProvider).connect();
              if (!ok && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n.activityConnectFailed)),
                );
              }
            },
            child: Text(l10n.activityConnectCta),
          ),
        ],
      ),
    );
  }
}
