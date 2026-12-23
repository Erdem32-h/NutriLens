import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/core/services/calorie_target_calculator.dart';
import 'package:nutrilens/core/theme/app_theme.dart';
import 'package:nutrilens/features/meals/domain/entities/meal_entry_entity.dart';
import 'package:nutrilens/features/meals/presentation/widgets/daily_nutrient_progress.dart';
import 'package:nutrilens/features/product/domain/entities/nutriments_entity.dart';
import 'package:nutrilens/features/profile/domain/entities/user_metrics_entity.dart';
import 'package:nutrilens/features/profile/presentation/providers/user_metrics_provider.dart';
import 'package:nutrilens/l10n/generated/app_localizations.dart';

MealEntryEntity _meal({double? protein, double? fiber}) => MealEntryEntity(
  id: '$protein-$fiber',
  userId: 'u1',
  mealName: 'Öğün',
  mealType: MealType.lunch,
  capturedAt: DateTime(2026, 12, 23, 12),
  nutriments: NutrimentsEntity(proteins: protein, fiber: fiber),
);

UserMetricsEntity _metrics({int birthYear = 1990}) => UserMetricsEntity(
  userId: 'u1',
  sex: BiologicalSex.male,
  birthYear: birthYear,
  heightCm: 180,
  weightKg: 80,
  activity: ActivityLevel.light,
  updatedAt: DateTime(2026),
);

Future<void> _pump(
  WidgetTester tester,
  List<MealEntryEntity> meals, {
  UserMetricsEntity? metrics,
  bool restricted = false,
  Locale locale = const Locale('tr'),
  double textScale = 1,
  double width = 400,
}) async {
  await tester.binding.setSurfaceSize(Size(width, 600));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        userMetricsProvider.overrideWith((ref) async => metrics),
        if (restricted) healthRestrictedProvider.overrideWithValue(true),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: Scaffold(body: DailyNutrientProgress(meals: meals)),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

double _barValue(WidgetTester tester, String key) => tester
    .widget<LinearProgressIndicator>(find.byKey(ValueKey('nutrient-bar-$key')))
    .value!;

void main() {
  final l10n = lookupAppLocalizations(const Locale('tr'));

  testWidgets('shows protein and fibre against the daily target', (
    tester,
  ) async {
    await _pump(tester, [
      _meal(protein: 20, fiber: 4),
      _meal(protein: 13, fiber: 6),
    ], metrics: _metrics());

    expect(find.text('33 / 66 g'), findsOneWidget);
    expect(find.text('10 / 25 g'), findsOneWidget);
    expect(_barValue(tester, 'protein'), 0.5);
    expect(_barValue(tester, 'fiber'), 0.4);
    expect(find.text(l10n.nutrientDataMissing), findsNothing);
    expect(find.byIcon(Icons.check_circle_rounded), findsNothing);
  });

  testWidgets('marks a target that has been reached', (tester) async {
    await _pump(tester, [_meal(protein: 90, fiber: 4)], metrics: _metrics());

    expect(_barValue(tester, 'protein'), 1);
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
  });

  testWidgets('does not call a target reached before the number says so', (
    tester,
  ) async {
    await _pump(tester, [_meal(protein: 10, fiber: 24.6)]);

    // 24.6 must not be shown as "25 / 25 g" without the check mark.
    expect(find.text('24 / 25 g'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_rounded), findsNothing);
  });

  testWidgets('says so when a meal has no value for a nutrient', (
    tester,
  ) async {
    await _pump(tester, [_meal(protein: 20), _meal(protein: 5, fiber: 3)]);

    expect(find.text('3 / 25 g'), findsOneWidget);
    expect(find.text(l10n.nutrientDataMissing), findsOneWidget);
  });

  testWidgets('shows only the amount of protein after a health "yes"', (
    tester,
  ) async {
    await _pump(
      tester,
      [_meal(protein: 20, fiber: 5)],
      metrics: _metrics(),
      restricted: true,
    );

    expect(find.text('20 g'), findsOneWidget);
    expect(find.byKey(const ValueKey('nutrient-bar-protein')), findsNothing);
    expect(find.text('5 / 25 g'), findsOneWidget);
  });

  testWidgets('takes no space before the first meal of the day', (
    tester,
  ) async {
    await _pump(tester, const []);

    expect(tester.getSize(find.byType(DailyNutrientProgress)).height, 0);
  });

  testWidgets('explains where the targets come from', (tester) async {
    await _pump(tester, [_meal(protein: 20, fiber: 5)]);

    await tester.tap(find.byIcon(Icons.info_outline_rounded));
    await tester.pumpAndSettle();
    expect(find.text(l10n.nutrientTargetsInfo), findsOneWidget);
  });

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('$locale: fits a small phone with large text', (tester) async {
      await _pump(
        tester,
        [_meal(protein: 120), _meal(protein: 20, fiber: 5)],
        metrics: _metrics(),
        locale: locale,
        textScale: 1.6,
        width: 280,
      );
      expect(tester.takeException(), isNull);
      // A bar without a real size would pass every check above (it did once).
      final bar = tester.getSize(
        find.byKey(const ValueKey('nutrient-bar-fiber')),
      );
      expect(bar.width, greaterThan(100));
      expect(bar.height, greaterThan(4));
    });
  }
}
