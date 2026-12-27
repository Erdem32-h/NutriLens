import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/router/route_names.dart';
import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/cozy_tile.dart';
import '../../../profile/presentation/providers/user_metrics_provider.dart';
import '../../../scanner/presentation/providers/scanner_mode_provider.dart';
import '../../domain/entities/meal_entry_entity.dart';
import '../providers/meal_provider.dart';
import 'daily_nutrient_progress.dart';

/// Günün toplam alınan kalorisi / günlük hedef özeti — sol dairesel ilerleme
/// halkası + sağ özet ve hızlı tarama aksiyonu.
class DailyTargetSummary extends ConsumerWidget {
  const DailyTargetSummary({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final l10n = context.l10n;
    final totalAsync = ref.watch(todayCalorieTotalProvider);
    final target = ref.watch(dailyCalorieTargetProvider);
    final meals = ref.watch(mealsProvider).value ?? const <MealEntryEntity>[];
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final todaysMeals = meals
        .where((m) => !m.capturedAt.isBefore(startOfDay))
        .toList();
    final mealsToday = todaysMeals.length;
    final hasEarlierMeals = meals.length > mealsToday;

    return totalAsync.when(
      data: (total) {
        final consumed = total.round();
        final over = consumed - target;
        final progress = target <= 0 ? 0.0 : (total / target).clamp(0.0, 1.0);
        final ringColor = over > 0 ? colors.error : colors.primary;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: cozyCardDecoration(context),
              child: Column(
                children: [
                  Row(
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
                                  progress: progress,
                                  activeColor: ringColor,
                                  trackColor: colors.border.withValues(
                                    alpha: 0.35,
                                  ),
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                              ),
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
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    l10n.todayMealCount(mealsToday),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: colors.textPrimary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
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
                              ],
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
                            if (mealsToday == 0 && hasEarlierMeals) ...[
                              const SizedBox(height: 8),
                              FilledButton.tonalIcon(
                                key: const ValueKey('today-add-meal'),
                                style: FilledButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                ),
                                onPressed: () {
                                  ref
                                          .read(
                                            pendingScannerModeProvider.notifier,
                                          )
                                          .state =
                                      1;
                                  context.goNamed(RouteNames.scanner);
                                },
                                icon: const Icon(
                                  Icons.center_focus_strong_rounded,
                                  size: 16,
                                ),
                                label: Text(l10n.scanFood),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  DailyNutrientProgress(meals: todaysMeals),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                l10n.metricsMedicalDisclaimer,
                style: TextStyle(fontSize: 11, color: colors.textMuted),
              ),
            ),
          ],
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (error, stackTrace) => const SizedBox.shrink(),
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
