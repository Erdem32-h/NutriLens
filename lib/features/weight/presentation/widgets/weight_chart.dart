import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/weight_entry.dart';
import '../../domain/weight_progress.dart';
import '../weight_actions.dart';

/// Weight over time, spaced by real dates, with the goal as a dashed line.
/// Only the first and last points are labelled; every exact value is in the
/// history list below the chart. Needs at least two [entries].
class WeightChart extends StatelessWidget {
  final List<WeightEntry> entries;
  final double? targetKg;

  const WeightChart({super.key, required this.entries, this.targetKg});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final date = DateFormat.MMMd(locale);
    final target = targetKg;
    final first = entries.first;
    final last = entries.last;
    final firstDate = date.format(DateTime.parse(first.day));
    final lastDate = date.format(DateTime.parse(last.day));
    final firstKg = formatKg(context, first.weightKg);
    final lastKg = formatKg(context, last.weightKg);
    final dateStyle = TextStyle(fontSize: 11, color: colors.textMuted);

    return Semantics(
      label:
          '$firstDate: ${l10n.weightValue(firstKg)}, '
          '$lastDate: ${l10n.weightValue(lastKg)}',
      excludeSemantics: true,
      // Time runs left to right in every language.
      child: Directionality(
        textDirection: ui.TextDirection.ltr,
        child: Column(
          children: [
            SizedBox(
              height: 170,
              width: double.infinity,
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _WeightPainter(
                    entries: entries,
                    targetKg: target,
                    firstLabel: firstKg,
                    lastLabel: lastKg,
                    targetLabel: target == null
                        ? null
                        : l10n.weightGoalValue(formatKg(context, target)),
                    line: colors.cozy.mint.ink,
                    surface: colors.background,
                    text: colors.textPrimary,
                    muted: colors.textMuted,
                    fontFamily: DefaultTextStyle.of(context).style.fontFamily,
                    textScaler: MediaQuery.textScalerOf(context),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(firstDate, style: dateStyle),
                Text(lastDate, style: dateStyle),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _WeightPainter extends CustomPainter {
  final List<WeightEntry> entries;
  final double? targetKg;
  final String firstLabel;
  final String lastLabel;
  final String? targetLabel;
  final Color line;
  final Color surface;
  final Color text;
  final Color muted;
  final String? fontFamily;
  final TextScaler textScaler;

  const _WeightPainter({
    required this.entries,
    required this.targetKg,
    required this.firstLabel,
    required this.lastLabel,
    required this.targetLabel,
    required this.line,
    required this.surface,
    required this.text,
    required this.muted,
    required this.fontFamily,
    required this.textScaler,
  });

  static const _inset = 6.0;

  TextPainter _label(String value, Color color, FontWeight weight) =>
      TextPainter(
        text: TextSpan(
          text: value,
          style: TextStyle(
            fontSize: 12,
            fontWeight: weight,
            color: color,
            fontFamily: fontFamily,
          ),
        ),
        textDirection: ui.TextDirection.ltr,
        textScaler: textScaler,
      )..layout();

  List<Offset> _points(Size size, double Function(double) yOf) {
    final start = DateTime.parse(entries.first.day);
    int hours(WeightEntry e) => DateTime.parse(e.day).difference(start).inHours;
    final span = hours(entries.last);
    return [
      for (final e in entries)
        Offset(
          _inset + (size.width - 2 * _inset) * hours(e) / span,
          yOf(e.weightKg),
        ),
    ];
  }

  void _paintTarget(Canvas canvas, Size size, double y, double lastY) {
    final dash = Paint()
      ..color = muted
      ..strokeWidth = 1;
    for (var x = 0.0; x < size.width; x += 8) {
      canvas.drawLine(Offset(x, y), Offset(x + 4, y), dash);
    }
    final label = _label(targetLabel!, muted, FontWeight.w500);
    // On the side of the line away from the data.
    final top = lastY <= y ? y + 3 : y - label.height - 3;
    label.paint(
      canvas,
      Offset(
        (size.width - label.width) / 2,
        top.clamp(0.0, size.height - label.height),
      ),
    );
  }

  void _paintLine(Canvas canvas, List<Offset> points) {
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
    // Daily weigh-ins would merge into a band of dots; past that density only
    // the labelled ends keep a marker.
    final marked = points.length <= 31 ? points : [points.first, points.last];
    for (final p in marked) {
      canvas.drawCircle(p, 6, Paint()..color = surface);
      canvas.drawCircle(p, 4, Paint()..color = line);
    }
  }

  void _paintValue(
    Canvas canvas,
    Size size,
    String value,
    Offset p, {
    required bool atEnd,
  }) {
    final label = _label(value, text, FontWeight.w700);
    final above = p.dy - label.height - 8;
    label.paint(
      canvas,
      Offset(
        atEnd ? size.width - label.width : 0,
        above < 0 ? p.dy + 8 : above,
      ),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final target = targetKg;
    final (lo, hi) = weightAxisRange([
      for (final e in entries) e.weightKg,
      ?target,
    ]);
    double yOf(double kg) => size.height * (hi - kg) / (hi - lo);
    final points = _points(size, yOf);

    if (target != null) {
      _paintTarget(canvas, size, yOf(target), points.last.dy);
    }
    _paintLine(canvas, points);
    _paintValue(canvas, size, firstLabel, points.first, atEnd: false);
    _paintValue(canvas, size, lastLabel, points.last, atEnd: true);
  }

  @override
  bool shouldRepaint(_WeightPainter old) =>
      old.entries != entries ||
      old.targetKg != targetKg ||
      old.targetLabel != targetLabel ||
      old.line != line ||
      old.surface != surface ||
      old.textScaler != textScaler;
}
