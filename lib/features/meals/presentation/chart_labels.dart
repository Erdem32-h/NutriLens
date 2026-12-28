import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../domain/entities/calorie_chart_data.dart';

/// Text under the bar or point at [index] of the period starting at [start].
String chartLabel(
  BuildContext context,
  CaloriePeriod period,
  DateTime start,
  int index,
) {
  final locale = Localizations.localeOf(context).toString();
  return switch (period) {
    CaloriePeriod.week => DateFormat.E(
      locale,
    ).format(DateTime(start.year, start.month, start.day + index)),
    CaloriePeriod.month => '${index + 1}',
    CaloriePeriod.year => DateFormat.MMM(
      locale,
    ).format(DateTime(start.year, index + 1)),
  };
}

/// A month has no room for every label: 1, 8, 15, 22, 29.
bool showsChartLabel(CaloriePeriod period, int index) =>
    period != CaloriePeriod.month || index % 7 == 0;
