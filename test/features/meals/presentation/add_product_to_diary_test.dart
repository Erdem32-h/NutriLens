import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/core/analytics/analytics_event.dart';
import 'package:nutrilens/features/meals/presentation/widgets/add_product_to_diary_button.dart';
import 'package:nutrilens/features/product/domain/entities/nutriments_entity.dart';
import 'package:nutrilens/features/product/domain/entities/product_entity.dart';

import 'quick_add_harness.dart';

const _bar = ProductEntity(
  barcode: '869',
  productName: 'Yulaf bar',
  brands: 'Eti',
  ingredientsText: 'yulaf',
  nutriments: NutrimentsEntity(energyKcal: 400),
  hpScore: 62,
);

void main() {
  Future<QuickAddHarness> open(WidgetTester tester) async {
    final h = await pumpQuickAdd(
      tester,
      const AddProductToDiaryButton(product: _bar),
    );
    await tester.tap(find.text('Günlüğe ekle'));
    await tester.pumpAndSettle();
    return h;
  }

  Finder saveButton() => find.descendant(
    of: find.byType(BottomSheet),
    matching: find.widgetWithText(FilledButton, 'Günlüğe ekle'),
  );

  testWidgets('saves the amount that was eaten', (tester) async {
    final h = await open(tester);
    expect(find.text('400 kcal'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '40');
    await tester.pump();
    expect(find.text('160 kcal'), findsOneWidget);

    await tester.tap(saveButton());
    await tester.pumpAndSettle();

    final meal = (await h.meals()).single;
    expect(meal.mealName, 'Yulaf bar');
    expect(meal.calories, 160);
    expect(meal.portionGrams, 40);
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text('Bugüne eklendi: Yulaf bar'), findsOneWidget);
    expect(h.analytics.props[FunnelEvents.mealAdded], {'source': 'barcode'});
  });

  testWidgets('a preset fills the amount', (tester) async {
    await open(tester);
    await tester.tap(find.text('50'));
    await tester.pump();
    expect(find.text('200 kcal'), findsOneWidget);
  });

  testWidgets('an impossible amount is refused', (tester) async {
    final h = await open(tester);
    for (final amount in ['', '0', '2001']) {
      await tester.enterText(find.byType(TextField), amount);
      await tester.pump();
      expect(tester.widget<FilledButton>(saveButton()).onPressed, isNull);
    }
    expect(find.text('1 ile 2000 arasında bir miktar yaz.'), findsOneWidget);
    expect(await h.meals(), isEmpty);
  });
}
