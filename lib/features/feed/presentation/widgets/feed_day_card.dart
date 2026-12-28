import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../config/router/route_names.dart';
import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/cozy_tile.dart';
import '../../../meals/presentation/meal_display.dart';
import '../../domain/feed_item.dart';
import 'feed_tile.dart';

/// One day of the feed. Today links to the full meal list, since its calories
/// are already on the card above; earlier days show theirs.
class FeedDayCard extends StatelessWidget {
  final FeedDay day;

  const FeedDayCard({super.key, required this.day});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final isToday = DateUtils.isSameDay(day.date, DateTime.now());
    final kcal = feedDayCalories(day).round();

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: cozyCardDecoration(context),
      child: Material(
        color: Colors.transparent,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 16, end: 8),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        dayLabel(context, day.date),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                    if (isToday)
                      TextButton.icon(
                        onPressed: () => context.pushNamed(RouteNames.mealLog),
                        iconAlignment: IconAlignment.end,
                        icon: const Icon(Icons.chevron_right_rounded),
                        label: Text(l10n.allMeals),
                      )
                    else if (kcal > 0)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Text(
                          l10n.feedKcal(
                            NumberFormat.decimalPattern(
                              Localizations.localeOf(context).toLanguageTag(),
                            ).format(kcal),
                          ),
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: colors.textSecondary,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (day.items.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Text(
                  l10n.feedEmpty,
                  style: TextStyle(color: colors.textMuted),
                ),
              ),
            for (final (index, item) in day.items.indexed) ...[
              if (index > 0)
                Divider(
                  height: 1,
                  indent: 68,
                  color: colors.border.withValues(alpha: 0.35),
                ),
              FeedTile(item: item),
            ],
            if (day.items.isNotEmpty) const SizedBox(height: 6),
          ],
        ),
      ),
    );
  }
}
