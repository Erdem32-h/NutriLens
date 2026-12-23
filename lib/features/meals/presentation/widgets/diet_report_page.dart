import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../../../core/extensions/l10n_extension.dart';
import '../../../../core/services/pdf_image_document.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/diet_report.dart';
import '../../domain/entities/meal_entry_entity.dart';
import '../meal_display.dart';

/// Age, height and weight, only when the user chose to add them.
typedef DietReportBody = ({
  int age,
  int heightCm,
  double weightKg,
  double? targetKg,
  double? changeKg,
});

const _dailyRowHeight = 15.0;
const _mealRowHeight = 24.0;
const _mealRowsPerPage = 27;

const _dailyNutrients = [
  ReportNutrient.calories,
  ReportNutrient.protein,
  ReportNutrient.carbohydrate,
  ReportNutrient.fat,
  ReportNutrient.fiber,
];

/// Every page of the report: the summary, then the meal list. The screen shows
/// these same widgets, so the preview cannot differ from the PDF.
List<Widget> dietReportPages(DietReport report, {DietReportBody? body}) {
  final mealPages = report.mealPages(_mealRowsPerPage);
  final count = mealPages.length + 1;
  return [
    _Page(
      number: 1,
      count: count,
      partialNote: report.hasPartial,
      child: _SummaryPage(report: report, body: body),
    ),
    for (final (i, rows) in mealPages.indexed)
      _Page(
        number: i + 2,
        count: count,
        partialNote: false,
        child: _MealsPage(rows: rows),
      ),
  ];
}

/// An A4 sheet, one logical pixel per PDF point. Paper looks the same whatever
/// the phone's dark mode and text size are.
class _Page extends StatelessWidget {
  final int number;
  final int count;
  final bool partialNote;
  final Widget child;

  const _Page({
    required this.number,
    required this.count,
    required this.partialNote,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return MediaQuery.withNoTextScaling(
      child: Theme(
        data: AppTheme.light,
        child: Builder(
          builder: (context) {
            final small = _text(context, 7, color: context.colors.textMuted);
            return Material(
              color: Colors.white,
              child: SizedBox(
                width: kPdfPageWidth.toDouble(),
                height: kPdfPageHeight.toDouble(),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(36, 32, 36, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: child),
                      if (partialNote)
                        Text(l10n.dietReportPartial, style: small),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Expanded(
                            child: Text(l10n.dietReportNote, style: small),
                          ),
                          const SizedBox(width: 12),
                          Text('NutriLens · $number / $count', style: small),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SummaryPage extends StatelessWidget {
  final DietReport report;
  final DietReportBody? body;

  const _SummaryPage({required this.report, required this.body});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final locale = Localizations.localeOf(context).toString();
    final date = DateFormat.yMMMd(locale);
    final body = this.body;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.dietReportHeading,
          style: _text(context, 18, weight: FontWeight.w700),
        ),
        const SizedBox(height: 2),
        Text(
          '${date.format(report.from)} – ${date.format(report.to)}',
          style: _text(context, 10),
        ),
        Text(
          l10n.dietReportLogged(
            report.days.length,
            report.periodDays,
            report.mealCount,
          ),
          style: _text(context, 9, color: colors.textSecondary),
        ),
        const SizedBox(height: 8),
        Container(height: 2, color: colors.primary),
        if (body != null) ...[
          const SizedBox(height: 8),
          _Cells([
            (l10n.metricsAgeLabel, '${body.age}'),
            (l10n.metricsHeightLabel, '${body.heightCm}'),
            (l10n.metricsWeightLabel, _number(locale, body.weightKg, 1)),
            if (body.targetKg case final target?)
              (l10n.metricsTargetWeightLabel, _number(locale, target, 1)),
            if (body.changeKg case final change?)
              (
                l10n.dietReportWeightChange,
                // The mark keeps the sign left of the number in Arabic.
                '\u200E${NumberFormat('+0.0;-0.0;0.0', locale).format(change)}',
              ),
          ]),
        ],
        const SizedBox(height: 12),
        _Heading(l10n.dietReportAverage),
        _Cells([
          for (final nutrient in ReportNutrient.values)
            (
              _label(l10n, nutrient),
              _amount(
                locale,
                report.average(nutrient),
                unit: nutrient == ReportNutrient.calories ? 'kcal' : 'g',
                digits: nutrient == ReportNutrient.salt ? 1 : 0,
              ),
            ),
        ]),
        const SizedBox(height: 12),
        _Heading(l10n.dietReportDaily),
        _TableRow.header(
          height: _dailyRowHeight,
          columns: _dailyColumns,
          cells: [
            l10n.dietReportDay,
            l10n.dietReportMeal,
            for (final n in _dailyNutrients) _columnTitle(l10n, n),
          ],
        ),
        for (final day in report.days)
          _TableRow(
            height: _dailyRowHeight,
            columns: _dailyColumns,
            cells: [
              DateFormat.MMMEd(locale).format(day.day),
              '${day.meals.length}',
              for (final n in _dailyNutrients) _amount(locale, day.amount(n)),
            ],
          ),
      ],
    );
  }
}

class _MealsPage extends StatelessWidget {
  final List<DietReportRow> rows;

  const _MealsPage({required this.rows});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toString();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Heading(l10n.dietReportMeals),
        _TableRow.header(
          height: _mealRowHeight,
          columns: _mealColumns,
          cells: [
            l10n.dietReportTime,
            l10n.dietReportMeal,
            l10n.dietReportFood,
            '${l10n.dietReportAmount} (g)',
            for (final n in _dailyNutrients) _columnTitle(l10n, n),
          ],
        ),
        for (final row in rows)
          if (row.meal case final meal?)
            _TableRow(
              height: _mealRowHeight,
              columns: _mealColumns,
              cells: [
                DateFormat.Hm(locale).format(meal.capturedAt),
                mealTypeLabel(l10n, meal.mealType),
                displayMealName(l10n, meal),
                if (meal.portionGrams case final grams?) '$grams' else '–',
                for (final n in _dailyNutrients) _mealAmount(locale, meal, n),
              ],
            )
          else
            Container(
              height: _mealRowHeight,
              alignment: AlignmentDirectional.bottomStart,
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                DateFormat.MMMMEEEEd(locale).format(row.day),
                style: _text(context, 9, weight: FontWeight.w700),
              ),
            ),
      ],
    );
  }

  static String _mealAmount(
    String locale,
    MealEntryEntity meal,
    ReportNutrient nutrient,
  ) {
    final value = nutrient.of(meal);
    return value == null ? '–' : _number(locale, value, 0);
  }
}

/// Column widths in points; null takes what is left.
const List<double?> _dailyColumns = [null, 50, 70, 70, 80, 70, 70];
const List<double?> _mealColumns = [34, 66, null, 44, 40, 40, 48, 36, 36];

/// Text columns of the meal list; everything after them is a number.
int _textColumns(List<double?> columns) => columns == _mealColumns ? 3 : 1;

class _TableRow extends StatelessWidget {
  final double height;
  final List<double?> columns;
  final List<String> cells;
  final bool header;

  const _TableRow({
    required this.height,
    required this.columns,
    required this.cells,
  }) : header = false;

  const _TableRow.header({
    required this.height,
    required this.columns,
    required this.cells,
  }) : header = true;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final style = _text(
      context,
      header ? 7.5 : 8.5,
      weight: header ? FontWeight.w700 : FontWeight.w400,
      color: header ? colors.textSecondary : null,
    );
    return Container(
      height: height,
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: header ? colors.textMuted : colors.border,
            width: 0.5,
          ),
        ),
      ),
      child: Row(
        children: [
          for (final (i, cell) in cells.indexed)
            if (columns[i] case final width?)
              SizedBox(width: width, child: _cell(i, cell, style))
            else
              Expanded(child: _cell(i, cell, style)),
        ],
      ),
    );
  }

  Widget _cell(int index, String text, TextStyle style) {
    final isText = index < _textColumns(columns);
    // Names may use two lines and are then cut; numbers and column titles
    // shrink instead, because half a number is a wrong number.
    if (isText && !header) {
      return Container(
        padding: const EdgeInsetsDirectional.only(end: 6),
        alignment: AlignmentDirectional.centerStart,
        child: Text(
          text,
          style: style,
          // By its own letters, not the page's: on an Arabic page
          // "2 yumurta, 1 ayran" would otherwise end with the 2.
          textDirection: Bidi.detectRtlDirectionality(text)
              ? TextDirection.rtl
              : TextDirection.ltr,
          maxLines: height > _dailyRowHeight ? 2 : 1,
          overflow: TextOverflow.ellipsis,
        ),
      );
    }
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 4),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: isText
            ? AlignmentDirectional.centerStart
            : AlignmentDirectional.centerEnd,
        child: Text(text, style: style),
      ),
    );
  }
}

/// A row of small "title over number" boxes of equal width.
class _Cells extends StatelessWidget {
  final List<(String, String)> cells;

  const _Cells(this.cells);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    Widget line(String text, TextStyle style) => FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: Text(text, style: style),
    );
    return Row(
      children: [
        for (final (i, (title, value)) in cells.indexed) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
              decoration: BoxDecoration(
                border: Border.all(color: colors.border, width: 0.5),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  line(title, _text(context, 7.5, color: colors.textSecondary)),
                  const SizedBox(height: 2),
                  line(value, _text(context, 11, weight: FontWeight.w700)),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _Heading extends StatelessWidget {
  final String text;

  const _Heading(this.text);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Text(text, style: _text(context, 11, weight: FontWeight.w700)),
  );
}

TextStyle _text(
  BuildContext context,
  double size, {
  FontWeight weight = FontWeight.w400,
  Color? color,
}) => Theme.of(context).textTheme.bodyMedium!.copyWith(
  fontSize: size,
  fontWeight: weight,
  height: 1.2,
  letterSpacing: 0,
  color: color ?? context.colors.textPrimary,
);

String _label(AppLocalizations l10n, ReportNutrient nutrient) =>
    switch (nutrient) {
      ReportNutrient.calories => l10n.caloriesLabel,
      ReportNutrient.protein => l10n.proteinLabel,
      ReportNutrient.carbohydrate => l10n.carbohydrateLabel,
      ReportNutrient.fat => l10n.fatLabel,
      ReportNutrient.fiber => l10n.fiberLabel,
      ReportNutrient.sugar => l10n.sugarLabel,
      ReportNutrient.salt => l10n.saltLabel,
    };

String _columnTitle(AppLocalizations l10n, ReportNutrient nutrient) =>
    nutrient == ReportNutrient.calories
    ? 'kcal'
    : '${_label(l10n, nutrient)} (g)';

String _number(String locale, double value, int digits) =>
    NumberFormat.decimalPatternDigits(
      locale: locale,
      decimalDigits: digits,
    ).format(value);

String _amount(
  String locale,
  ReportAmount amount, {
  String? unit,
  int digits = 0,
}) {
  final value = amount.value;
  if (value == null) return '–';
  return [
    _number(locale, value, digits),
    if (unit != null) ' $unit',
    if (amount.partial) '*',
  ].join();
}
