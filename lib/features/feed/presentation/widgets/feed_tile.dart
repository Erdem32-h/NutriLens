import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../config/router/route_names.dart';
import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_tap_card.dart';
import '../../../../core/widgets/cozy_tile.dart';
import '../../../meals/presentation/widgets/meal_tile.dart';
import '../../domain/feed_item.dart';

/// One feed entry. Meals look and behave as they do in the meal log.
class FeedTile extends StatelessWidget {
  final FeedItem item;

  const FeedTile({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return switch (item) {
      MealFeedItem(:final meal) => MealTile(meal: meal),
      WaterFeedItem(:final water) => _EventRow(
        icon: Icons.water_drop_rounded,
        title: l10n.waterTitle,
        detail: l10n.waterGlassesProgress(water.glasses, water.goalGlasses),
        at: (item as WaterFeedItem).hasTime ? item.at : null,
        route: RouteNames.water,
      ),
      FastingFeedItem(:final session, :final at) => _EventRow(
        icon: Icons.timer_outlined,
        title: l10n.fastingTitle,
        // A running fast shows its start: the card above counts it live.
        detail: session.endedAt == null
            ? null
            : l10n.fastingElapsed(_hoursMinutes(session.elapsed(at))),
        at: session.endedAt ?? session.startedAt,
        route: RouteNames.fasting,
      ),
    };
  }

  static String _hoursMinutes(Duration d) =>
      '${d.inHours}:${(d.inMinutes % 60).toString().padLeft(2, '0')}';
}

class _EventRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? detail;
  final DateTime? at;
  final String route;

  const _EventRow({
    required this.icon,
    required this.title,
    required this.detail,
    required this.at,
    required this.route,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final time = at == null
        ? null
        : DateFormat.Hm(
            Localizations.localeOf(context).toString(),
          ).format(at!.toLocal());

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: AppTapCard(
        onTap: () => context.pushNamed(route),
        semanticLabel: title,
        borderRadius: BorderRadius.circular(24),
        decoration: cozyCardDecoration(context),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(icon, color: colors.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    if (detail case final text?)
                      Text(
                        text,
                        style: TextStyle(color: colors.textMuted, fontSize: 12),
                      ),
                  ],
                ),
              ),
              if (time != null)
                Text(time, style: TextStyle(color: colors.textMuted)),
            ],
          ),
        ),
      ),
    );
  }
}
