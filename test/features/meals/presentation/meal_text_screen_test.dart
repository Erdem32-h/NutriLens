import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/core/analytics/analytics_event.dart';
import 'package:nutrilens/core/services/anthropic_ai_service.dart';
import 'package:nutrilens/core/services/gemini_ai_service.dart';
import 'package:nutrilens/features/meals/domain/entities/meal_entry_entity.dart';
import 'package:nutrilens/features/meals/presentation/screens/meal_text_screen.dart';
import 'package:nutrilens/features/meals/presentation/widgets/quick_add_meal_card.dart';
import 'package:nutrilens/features/product/domain/entities/nutriments_entity.dart';

import 'quick_add_harness.dart';

const _estimate = RecalcResult(
  portionGrams: 180,
  nutriments: NutrimentsEntity(
    energyKcal: 260,
    proteins: 16,
    carbohydrates: 20,
    fat: 12,
  ),
);

void main() {
  Future<void> calculate(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.pump();
    await tester.tap(find.text('Hesapla'));
    await tester.pumpAndSettle();
  }

  testWidgets('typed food is estimated, shown and saved', (tester) async {
    final gemini = FakeTextGemini(() async => _estimate);
    final h = await pumpQuickAdd(
      tester,
      const QuickAddMealCard(),
      gemini: gemini,
    );
    await tester.tap(find.text('Ne yedin? Yaz, hesaplayalım'));
    await tester.pumpAndSettle();

    await calculate(tester, '2 yumurta, 1 dilim ekmek');
    expect(gemini.requests.single.text, '2 yumurta, 1 dilim ekmek');
    // Without it the server estimates one default portion and drops the
    // amounts the user wrote.
    expect(gemini.requests.single.note, isNotEmpty);
    expect(find.text('260 kcal'), findsOneWidget);

    await tester.tap(find.text('Kahvaltı'));
    await tester.pump();
    await tester.tap(find.text('Öğünlere kaydet'));
    await tester.pumpAndSettle();

    expect(find.byType(MealTextScreen), findsNothing);
    expect(find.text('Geri al'), findsOneWidget);
    final meal = (await h.meals()).single;
    expect(meal.mealName, '2 yumurta, 1 dilim ekmek');
    expect(meal.mealType, MealType.breakfast);
    expect(meal.calories, 260);
    expect(meal.portionGrams, 180);
    expect(meal.hpScore, isNotNull);
    expect(h.analytics.props[FunnelEvents.mealAdded], {'source': 'text'});
  });

  testWidgets('changing the text drops the old estimate', (tester) async {
    await pumpQuickAdd(
      tester,
      const MealTextScreen(),
      gemini: FakeTextGemini(() async => _estimate),
    );
    await calculate(tester, '2 yumurta');

    await tester.enterText(find.byType(TextField), '6 yumurta');
    await tester.pump();

    expect(find.text('260 kcal'), findsNothing);
    expect(find.text('Öğünlere kaydet'), findsNothing);
  });

  testWidgets('text without food cannot be saved', (tester) async {
    await pumpQuickAdd(
      tester,
      const MealTextScreen(),
      gemini: FakeTextGemini(
        () async => const RecalcResult(
          portionGrams: 0,
          nutriments: NutrimentsEntity(energyKcal: 0, fat: 0, proteins: 0),
        ),
      ),
    );

    await calculate(tester, 'asdf');

    expect(
      find.textContaining('Bu yazıdan besin değeri çıkaramadık'),
      findsOneWidget,
    );
    expect(find.text('Öğünlere kaydet'), findsNothing);
  });

  testWidgets('a zero-calorie drink can still be saved', (tester) async {
    await pumpQuickAdd(
      tester,
      const MealTextScreen(),
      gemini: FakeTextGemini(
        () async => const RecalcResult(
          portionGrams: 200,
          nutriments: NutrimentsEntity(energyKcal: 0),
        ),
      ),
    );

    await calculate(tester, '1 bardak şekersiz çay');

    expect(find.text('0 kcal'), findsOneWidget);
    expect(find.text('Öğünlere kaydet'), findsOneWidget);
  });

  testWidgets('offline keeps the text and says so', (tester) async {
    final gemini = FakeTextGemini(
      () async => throw const GeminiServiceException('offline'),
    );
    await pumpQuickAdd(tester, const MealTextScreen(), gemini: gemini);

    await calculate(tester, '1 kase çorba');

    expect(find.textContaining('Sunucuya ulaşılamadı'), findsOneWidget);
    expect(find.text('1 kase çorba'), findsOneWidget);

    gemini.reply = () async => _estimate;
    await tester.tap(find.text('Hesapla'));
    await tester.pumpAndSettle();
    expect(find.text('260 kcal'), findsOneWidget);
    expect(find.textContaining('Sunucuya ulaşılamadı'), findsNothing);
  });
}
