import 'package:flutter/material.dart';

import 'share_card_palette.dart';

/// Pure, fixed-size (360x360 logical) card for sharing the 7-day summary.
class WeeklySummaryShareCard extends StatelessWidget {
  final int loggedDays;
  final int totalMeals;
  final int avgDailyCalories;
  final String title;
  final String daysLabel;
  final String mealsLabel;
  final String avgCaloriesLabel;
  final String footer;

  const WeeklySummaryShareCard({
    super.key,
    required this.loggedDays,
    required this.totalMeals,
    required this.avgDailyCalories,
    required this.title,
    required this.daysLabel,
    required this.mealsLabel,
    required this.avgCaloriesLabel,
    required this.footer,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 360,
      height: 360,
      color: ShareCardPalette.bg,
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.insights_rounded,
                size: 24,
                color: ShareCardPalette.brand,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: ShareCardPalette.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: ShareCardPalette.surface,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$avgDailyCalories kcal',
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    color: ShareCardPalette.brand,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  avgCaloriesLabel,
                  style: const TextStyle(
                    fontSize: 13,
                    color: ShareCardPalette.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _statBox('$loggedDays', daysLabel),
              const SizedBox(width: 12),
              _statBox('$totalMeals', mealsLabel),
            ],
          ),
          const Spacer(),
          Row(
            children: [
              const Icon(
                Icons.qr_code_2_rounded,
                size: 28,
                color: ShareCardPalette.brand,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  footer,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: ShareCardPalette.brand,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statBox(String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: ShareCardPalette.surface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: ShareCardPalette.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                color: ShareCardPalette.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
