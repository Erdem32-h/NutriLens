import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/features/meals/presentation/widgets/calorie_period_selector.dart';
import 'package:nutrilens/core/theme/app_theme.dart';
import 'package:nutrilens/features/meals/presentation/providers/meal_chart_provider.dart';
import 'package:nutrilens/l10n/generated/app_localizations.dart';

void main() {
  testWidgets('hafta etiketi, verinin okunduğu aralığı izler', (tester) async {
    var start = DateTime(2026, 3, 23);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          trendsRangeProvider.overrideWith(
            (ref) => (
              start: start,
              end: DateTime(start.year, start.month, start.day + 7),
            ),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          locale: const Locale('tr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: CaloriePeriodSelector()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('23 Mar – 29 Mar'), findsOneWidget);

    // Sunday night to Monday morning, with the screen left open.
    start = DateTime(2026, 3, 30);
    ProviderScope.containerOf(
      tester.element(find.byType(CaloriePeriodSelector)),
    ).invalidate(trendsRangeProvider);
    await tester.pumpAndSettle();
    expect(find.text('30 Mar – 5 Nis'), findsOneWidget);
  });
}
