import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../meals/domain/entities/calorie_chart_data.dart';
import '../../../meals/presentation/chart_labels.dart';

/// Middle of slot [index] when [width] is shared by [count] of them.
double chartX(int index, int count, double width, {required bool rtl}) {
  final x = (index + 0.5) * width / count;
  return rtl ? width - x : x;
}

/// One series over a week, month or year; null is a day nothing is known of.
class HealthChart extends StatelessWidget {
  final List<double?> values;

  /// A line for what goes up and down (heart rate), bars for amounts.
  final bool line;
  final CaloriePeriod period;
  final DateTime start;
  final Color color;
  final String semanticsLabel;

  const HealthChart({
    super.key,
    required this.values,
    required this.line,
    required this.period,
    required this.start,
    required this.color,
    required this.semanticsLabel,
  });

  static const _height = 120.0;
  static const _labelHeight = 24.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      label: semanticsLabel,
      child: ExcludeSemantics(
        child: Column(
          children: [
            RepaintBoundary(
              child: CustomPaint(
                size: const Size(double.infinity, _height),
                painter: _HealthChartPainter(
                  values: values,
                  line: line,
                  color: color,
                  baseline: colors.textMuted.withValues(alpha: 0.25),
                  rtl: Directionality.of(context) == TextDirection.rtl,
                ),
              ),
            ),
            SizedBox(
              height: _labelHeight,
              child: Row(
                children: [
                  for (var i = 0; i < values.length; i++)
                    Expanded(
                      child: Text(
                        showsChartLabel(period, i)
                            ? chartLabel(context, period, start, i)
                            : '',
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.visible,
                        style: TextStyle(fontSize: 10, color: colors.textMuted),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HealthChartPainter extends CustomPainter {
  final List<double?> values;
  final bool line;
  final Color color;
  final Color baseline;
  final bool rtl;

  const _HealthChartPainter({
    required this.values,
    required this.line,
    required this.color,
    required this.baseline,
    required this.rtl,
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawLine(
      Offset(0, size.height),
      Offset(size.width, size.height),
      Paint()..color = baseline,
    );
    final known = values.nonNulls;
    if (known.isEmpty) return;
    line ? _paintLine(canvas, size, known) : _paintBars(canvas, size, known);
  }

  double _x(int index, Size size) =>
      chartX(index, values.length, size.width, rtl: rtl);

  void _paintBars(Canvas canvas, Size size, Iterable<double> known) {
    final highest = known.reduce(math.max);
    if (highest <= 0) return;
    final slot = size.width / values.length;
    final width = slot - (values.length > 12 ? 3 : 10);
    final paint = Paint()..color = color;
    for (final (i, value) in values.indexed) {
      if (value == null) continue;
      final x = _x(i, size);
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTRB(
            x - width / 2,
            size.height * (1 - value / highest),
            x + width / 2,
            size.height,
          ),
          topLeft: const Radius.circular(4),
          topRight: const Radius.circular(4),
        ),
        paint,
      );
    }
  }

  void _paintLine(Canvas canvas, Size size, Iterable<double> known) {
    final low = known.reduce(math.min) * 0.9;
    final span = known.reduce(math.max) * 1.1 - low;
    if (span <= 0) return;
    final stroke = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final dot = Paint()..color = color;
    final radius = values.length > 12 ? 2.5 : 4.0;
    Offset? previous;
    for (final (i, value) in values.indexed) {
      if (value == null) {
        // A gap stays a gap: joining over it would invent values.
        previous = null;
        continue;
      }
      final point = Offset(
        _x(i, size),
        size.height * (1 - (value - low) / span),
      );
      if (previous != null) canvas.drawLine(previous, point, stroke);
      canvas.drawCircle(point, radius, dot);
      previous = point;
    }
  }

  @override
  bool shouldRepaint(_HealthChartPainter old) =>
      !listEquals(old.values, values) ||
      old.line != line ||
      old.color != color ||
      old.baseline != baseline ||
      old.rtl != rtl;
}
