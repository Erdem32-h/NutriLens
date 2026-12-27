import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/cozy_tile.dart';
import '../../../profile/presentation/providers/user_metrics_provider.dart';
import '../../domain/entities/meal_entry_entity.dart';
import '../providers/meal_provider.dart';
import 'daily_nutrient_progress.dart';

/// Günün toplam alınan kalorisi / günlük hedef özeti: ilerleme halkası, öğün
/// sayısı ve besin ilerlemesi. [footer] aynı kartın altına eklenir ve kalori
/// okunamasa da görünür.
class DailyTargetSummary extends ConsumerWidget {
  /// Halka satırına dokununca.
  final VoidCallback? onTap;
  final Widget? footer;

  const DailyTargetSummary({super.key, this.onTap, this.footer});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final l10n = context.l10n;
    final target = ref.watch(dailyCalorieTargetProvider);
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final todaysMeals = [
      for (final m
          in ref.watch(mealsProvider).value ?? const <MealEntryEntity>[])
        if (!m.capturedAt.isBefore(startOfDay)) m,
    ];

    return Container(
      decoration: cozyCardDecoration(context),
      child: Material(
        color: Colors.transparent,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ref
                .watch(todayCalorieTotalProvider)
                .when(
                  // A failed read is retried for a while: say so meanwhile.
                  skipLoadingOnReload: true,
                  // Keeps the card's height while the first read runs.
                  loading: () => const SizedBox(height: 104),
                  error: (_, _) => Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      l10n.mealsLoadError,
                      style: TextStyle(color: colors.textMuted),
                    ),
                  ),
                  data: (total) => InkWell(
                    key: const ValueKey('today-ring'),
                    onTap: onTap,
                    borderRadius: BorderRadius.circular(24),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: _RingRow(
                        consumed: total.round(),
                        target: target,
                        mealsToday: todaysMeals.length,
                      ),
                    ),
                  ),
                ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DailyNutrientProgress(meals: todaysMeals),
                  if (todaysMeals.isNotEmpty) const SizedBox(height: 10),
                  Text(
                    l10n.metricsMedicalDisclaimer,
                    style: TextStyle(fontSize: 11, color: colors.textMuted),
                  ),
                  if (footer != null) ...[
                    Divider(
                      height: 24,
                      color: colors.border.withValues(alpha: 0.35),
                    ),
                    footer!,
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RingRow extends StatelessWidget {
  final int consumed;
  final int target;
  final int mealsToday;

  const _RingRow({
    required this.consumed,
    required this.target,
    required this.mealsToday,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final over = consumed - target;
    final ringColor = over > 0 ? colors.error : colors.primary;

    return Row(
      children: [
        SizedBox(
          width: 72,
          height: 72,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox.expand(
                child: CustomPaint(
                  painter: _CalorieRingPainter(
                    progress: target <= 0
                        ? 0
                        : (consumed / target).clamp(0.0, 1.0),
                    activeColor: ringColor,
                    trackColor: colors.border.withValues(alpha: 0.35),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '$consumed',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: colors.textPrimary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.todayMealCount(mealsToday),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: ringColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  l10n.dailyCalorieSummary(consumed, target),
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: ringColor,
                  ),
                ),
              ),
              if (over > 0) ...[
                const SizedBox(height: 6),
                Text(
                  l10n.dailyCalorieOver(over),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: colors.error,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _CalorieRingPainter extends CustomPainter {
  final double progress;
  final Color activeColor;
  final Color trackColor;

  _CalorieRingPainter({
    required this.progress,
    required this.activeColor,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 8.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    canvas.drawCircle(center, radius, trackPaint);

    if (progress > 0.001) {
      final activePaint = Paint()
        ..color = activeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * progress.clamp(0.0, 1.0),
        false,
        activePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CalorieRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.activeColor != activeColor ||
      oldDelegate.trackColor != trackColor;
}
