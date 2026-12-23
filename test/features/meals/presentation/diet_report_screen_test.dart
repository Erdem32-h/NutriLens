import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/core/analytics/analytics_event.dart';
import 'package:nutrilens/core/services/calorie_target_calculator.dart';
import 'package:nutrilens/core/services/pdf_image_document.dart';
import 'package:nutrilens/core/services/share_service.dart';
import 'package:nutrilens/features/meals/domain/diet_report.dart';
import 'package:nutrilens/features/meals/domain/entities/meal_entry_entity.dart';
import 'package:nutrilens/features/meals/presentation/screens/diet_report_screen.dart';
import 'package:nutrilens/features/meals/presentation/widgets/diet_report_page.dart';
import 'package:nutrilens/features/product/domain/entities/nutriments_entity.dart';
import 'package:nutrilens/features/profile/domain/entities/user_metrics_entity.dart';
import 'package:nutrilens/features/profile/presentation/providers/user_metrics_provider.dart';
import 'package:nutrilens/features/weight/domain/weight_entry.dart';
import 'package:nutrilens/l10n/generated/app_localizations.dart';

import 'quick_add_harness.dart';

/// Draws the real pages; only the phone's share sheet is replaced.
class _FakeShare extends ShareService {
  _FakeShare({this.result = true});

  final bool? result;
  List<PdfPageImage>? pages;
  String? fileName;

  @override
  Future<bool> sharePdf({
    required List<PdfPageImage> pages,
    required String fileName,
    Rect? origin,
  }) async {
    this.pages = pages;
    this.fileName = fileName;
    return result ?? (throw StateError('no share sheet'));
  }
}

MealEntryEntity _meal(int daysAgo, int index, {String name = 'Menemen'}) {
  final now = DateTime.now();
  return MealEntryEntity(
    id: '$daysAgo-$index',
    userId: quickAddUser,
    mealName: name,
    mealType: MealType.dinner,
    capturedAt: DateTime(now.year, now.month, now.day - daysAgo, 0, index),
    calories: 1234,
    portionGrams: 1250,
    nutriments: const NutrimentsEntity(
      proteins: 123.4,
      carbohydrates: 234.5,
      fat: 111,
      fiber: 22,
    ),
  );
}

UserMetricsEntity get _metrics => UserMetricsEntity(
  userId: quickAddUser,
  sex: BiologicalSex.male,
  birthYear: DateTime.now().year - 40,
  heightCm: 178,
  weightKg: 82.4,
  targetWeightKg: 75,
  activity: ActivityLevel.light,
  updatedAt: DateTime(2026),
);

const _l10n = Locale('tr');

void main() {
  final tr = lookupAppLocalizations(_l10n);

  Future<QuickAddHarness> open(
    WidgetTester tester, {
    required List<MealEntryEntity> meals,
    _FakeShare? share,
    bool metrics = false,
  }) => pumpQuickAdd(
    tester,
    const DietReportScreen(),
    meals: meals,
    // Tall enough for the list to build every page.
    size: const Size(430, 9000),
    overrides: [
      shareServiceProvider.overrideWithValue(share ?? _FakeShare()),
      userMetricsProvider.overrideWith(
        (ref) async => metrics ? _metrics : null,
      ),
    ],
  );

  testWidgets('a full month keeps every meal', (tester) async {
    await open(
      tester,
      meals: [
        for (var day = 0; day < 30; day++)
          for (var i = 0; i < 8; i++) _meal(day, i, name: 'Yemek $day-$i'),
      ],
    );

    expect(find.text(tr.dietReportLogged(30, 30, 240)), findsOneWidget);
    expect(find.text('Yemek 29-0'), findsOneWidget);
    expect(find.text('Yemek 0-7'), findsOneWidget);
  });

  testWidgets('a shorter period leaves the older meals out', (tester) async {
    await open(
      tester,
      meals: [
        _meal(0, 1),
        _meal(20, 1, name: 'Eski'),
      ],
    );
    expect(find.text('Eski'), findsOneWidget);

    await tester.tap(find.text(tr.dietReportPeriod(7)));
    await tester.pumpAndSettle();

    expect(find.text('Eski'), findsNothing);
    expect(find.text(tr.dietReportLogged(1, 7, 1)), findsOneWidget);
  });

  testWidgets('with nothing logged there is nothing to share', (tester) async {
    await open(tester, meals: const []);
    expect(find.text(tr.calorieChartEmptyPeriod), findsOneWidget);
    expect(find.text(tr.dietReportShare), findsNothing);
  });

  testWidgets('body data is added only when the user asks', (tester) async {
    await open(tester, meals: [_meal(0, 1)], metrics: true);
    expect(find.text('178'), findsNothing);

    await tester.tap(find.text(tr.dietReportIncludeBody));
    await tester.pumpAndSettle();

    expect(find.text('178'), findsOneWidget);
    expect(find.text('82,4'), findsOneWidget);
  });

  /// The share runs on real async work (drawing and compressing the pages).
  Future<void> tapShare(WidgetTester tester, bool Function() done) async {
    await tester.tap(find.text(tr.dietReportShare));
    for (var i = 0; i < 200 && !done(); i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    await tester.pump();
  }

  testWidgets('shares every page and records it', (tester) async {
    final share = _FakeShare();
    final h = await open(tester, meals: [_meal(0, 1)], share: share);

    await tapShare(tester, () => share.pages != null);

    expect(share.pages, hasLength(2));
    expect(share.pages!.map((p) => (p.width, p.height)).toSet(), {
      (kPdfPageWidth * 3, kPdfPageHeight * 3),
    });
    expect(share.fileName, matches(r'^nutrilens_\d{4}-\d\d-\d\d\.pdf$'));
    expect(h.analytics.names, contains(FunnelEvents.dietReportShared));
  });

  testWidgets('closing the share sheet is not a share', (tester) async {
    final share = _FakeShare(result: false);
    final h = await open(tester, meals: [_meal(0, 1)], share: share);

    await tapShare(tester, () => share.pages != null);

    expect(h.analytics.names, isNot(contains(FunnelEvents.dietReportShared)));
    expect(find.text(tr.shareFailed), findsNothing);
  });

  testWidgets('a failed share says so and can be tried again', (tester) async {
    final share = _FakeShare(result: null);
    await open(tester, meals: [_meal(0, 1)], share: share);

    await tapShare(tester, () => share.pages != null);

    expect(find.text(tr.shareFailed), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.bySubtype<FilledButton>()).onPressed,
      isNotNull,
    );
  });

  // The fullest report there can be: an overflow fails the test by itself.
  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('$locale: the fullest pages fit on the paper', (tester) async {
      await tester.binding.setSurfaceSize(const Size(600, 9000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final report = DietReport.build(
        [
          for (var day = 0; day < 30; day++)
            for (var i = 0; i < 6; i++)
              _meal(day, i, name: i.isEven ? 'Uzun isimli yemek ' * 8 : 'Çay'),
          _meal(0, 9).copyWith(nutriments: const NutrimentsEntity()),
        ],
        now: DateTime.now(),
        periodDays: 30,
      );
      final pages = dietReportPages(
        report,
        body: (
          age: 40,
          heightCm: 178,
          weightKg: 182.4,
          targetKg: 175.5,
          changeKg: -12.5,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: SingleChildScrollView(child: Column(children: pages)),
        ),
      );
      await tester.pumpAndSettle();

      expect(pages, hasLength(report.mealPages(27).length + 1));
      expect(
        find.text(lookupAppLocalizations(locale).dietReportPartial),
        findsOneWidget,
      );
    });
  }

  // In a right-to-left paragraph "2 yumurta, 1 ayran" is drawn as
  // "yumurta, 1 ayran 2", which reads as two ayran.
  testWidgets('a name keeps its own direction on an Arabic page', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(600, 1800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final report = DietReport.build(
      [_meal(0, 1, name: '2 yumurta, 1 ayran'), _meal(0, 2, name: '2 بيض')],
      now: DateTime.now(),
      periodDays: 7,
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: SingleChildScrollView(
          child: Column(
            children: dietReportPages(
              report,
              body: (
                age: 40,
                heightCm: 178,
                weightKg: 82,
                targetKg: null,
                changeKg: -2,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    /// Where a character of [text] is drawn, from the left.
    double x(String text, int index) => tester
        .renderObject<RenderParagraph>(find.text(text))
        .getBoxesForSelection(
          TextSelection(baseOffset: index, extentOffset: index + 1),
        )
        .single
        .left;

    expect(x('2 yumurta, 1 ayran', 0), lessThan(x('2 yumurta, 1 ayran', 2)));
    expect(x('2 بيض', 0), greaterThan(x('2 بيض', 2)));
    final change = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data!)
        .singleWhere((t) => t.endsWith('2.0') && t.contains('-'));
    expect(
      x(change, change.indexOf('-')),
      lessThan(x(change, change.length - 1)),
    );
  });

  test('weight change uses only the entries inside the period', () {
    final report = DietReport.build(
      const [],
      now: DateTime(2026, 12, 23),
      periodDays: 7,
    );
    const old = WeightEntry(day: '2026-12-16', weightKg: 90);
    const first = WeightEntry(day: '2026-12-17', weightKg: 84);
    const last = WeightEntry(day: '2026-12-23', weightKg: 82.5);

    expect(weightChangeIn(report, [old, first, last]), -1.5);
    expect(weightChangeIn(report, [old, last]), isNull);
  });
}
