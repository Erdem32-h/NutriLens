import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/features/meals/domain/diet_report.dart';
import 'package:nutrilens/features/meals/domain/entities/meal_entry_entity.dart';
import 'package:nutrilens/features/product/domain/entities/nutriments_entity.dart';

MealEntryEntity meal(
  DateTime at, {
  double kcal = 100,
  double? protein,
  String name = 'Yemek',
}) => MealEntryEntity(
  id: '$at$name',
  userId: 'u',
  mealName: name,
  mealType: MealType.lunch,
  capturedAt: at,
  calories: kcal,
  nutriments: NutrimentsEntity(proteins: protein),
);

void main() {
  final now = DateTime(2026, 12, 23, 14);

  test('the period includes today and ends with it', () {
    final report = DietReport.build(
      [
        meal(DateTime(2026, 12, 16, 23, 59), name: 'too old'),
        meal(DateTime(2026, 12, 17), name: 'first day'),
        meal(DateTime(2026, 12, 23, 13), name: 'today'),
      ],
      now: now,
      periodDays: 7,
    );

    expect(report.from, DateTime(2026, 12, 17));
    expect(report.to, DateTime(2026, 12, 23));
    expect(report.mealCount, 2);
    expect(report.days.map((d) => d.day), [
      DateTime(2026, 12, 17),
      DateTime(2026, 12, 23),
    ]);
  });

  test('days and their meals are in time order', () {
    final report = DietReport.build(
      [
        meal(DateTime(2026, 12, 23, 13), name: 'c'),
        meal(DateTime(2026, 12, 22, 9), name: 'a'),
        meal(DateTime(2026, 12, 23, 8), name: 'b'),
      ],
      now: now,
      periodDays: 7,
    );

    expect(report.days.expand((d) => d.meals).map((m) => m.mealName), [
      'a',
      'b',
      'c',
    ]);
  });

  test('averages are per logged day, not per calendar day', () {
    final report = DietReport.build(
      [
        meal(DateTime(2026, 12, 22, 9), kcal: 1000, protein: 40),
        meal(DateTime(2026, 12, 22, 19), kcal: 1000, protein: 20),
        meal(DateTime(2026, 12, 23, 9), kcal: 1000, protein: 20),
      ],
      now: now,
      periodDays: 30,
    );

    expect(report.average(ReportNutrient.calories).value, 1500);
    expect(report.average(ReportNutrient.protein).value, 40);
    expect(report.average(ReportNutrient.protein).partial, isFalse);
  });

  test('a meal without a value makes the day partial, not zero', () {
    final report = DietReport.build(
      [
        meal(DateTime(2026, 12, 23, 9), protein: 20),
        meal(DateTime(2026, 12, 23, 12)),
      ],
      now: now,
      periodDays: 7,
    );

    final protein = report.days.single.amount(ReportNutrient.protein);
    expect(protein.value, 20);
    expect(protein.partial, isTrue);
  });

  test(
    'a day with no value at all is unknown and stays out of the average',
    () {
      final report = DietReport.build(
        [
          meal(DateTime(2026, 12, 22, 9), protein: 60),
          meal(DateTime(2026, 12, 23, 9)),
        ],
        now: now,
        periodDays: 7,
      );

      expect(report.days.last.amount(ReportNutrient.protein).value, isNull);
      expect(report.average(ReportNutrient.protein).value, 60);
      expect(report.average(ReportNutrient.protein).partial, isTrue);
      expect(report.hasPartial, isTrue);
    },
  );

  group('meal pages', () {
    DietReport of(Map<int, int> mealsPerDay) => DietReport.build(
      [
        for (final MapEntry(key: day, value: count) in mealsPerDay.entries)
          for (var i = 0; i < count; i++)
            meal(DateTime(2026, 12, day, 8, i), name: '$day-$i'),
      ],
      now: now,
      periodDays: 7,
    );

    List<List<String>> pages(DietReport report, int rows) => [
      for (final page in report.mealPages(rows))
        [
          for (final row in page)
            row.meal == null ? '#${row.day.day}' : row.meal!.mealName,
        ],
    ];

    test('every meal follows its day heading', () {
      expect(pages(of({22: 1, 23: 2}), 10), [
        ['#22', '22-0', '#23', '23-0', '23-1'],
      ]);
    });

    test('a day split over two pages repeats its heading', () {
      expect(pages(of({23: 3}), 3), [
        ['#23', '23-0', '23-1'],
        ['#23', '23-2'],
      ]);
    });

    test('a heading is never left alone at the bottom', () {
      expect(pages(of({22: 1, 23: 1}), 3), [
        ['#22', '22-0'],
        ['#23', '23-0'],
      ]);
    });

    test('no meals, no pages', () => expect(pages(of({}), 3), isEmpty));
  });
}
