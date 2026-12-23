import 'package:flutter/rendering.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nutrilens/core/analytics/analytics_event.dart';
import 'package:nutrilens/features/fasting/domain/fasting_session.dart';
import 'package:nutrilens/features/meals/presentation/screens/meal_detail_screen.dart';
import 'package:nutrilens/features/meals/presentation/screens/meal_text_screen.dart';
import 'package:nutrilens/features/meals/presentation/widgets/quick_add_meal_card.dart';

import 'quick_add_harness.dart';

void main() {
  testWidgets('one tap logs a recent meal again for today', (tester) async {
    final h = await pumpQuickAdd(
      tester,
      const QuickAddMealCard(),
      meals: [savedMeal()],
    );

    await tester.tap(find.textContaining('Menemen'));
    await tester.pumpAndSettle();

    final meals = await h.meals();
    expect(meals, hasLength(2));
    expect(meals.first.calories, 320);
    expect(DateUtils.isSameDay(meals.first.capturedAt, DateTime.now()), isTrue);
    expect(find.text('Bugüne eklendi: Menemen'), findsOneWidget);
    expect(h.analytics.props[FunnelEvents.mealAdded], {'source': 'repeat'});
    // Tonight's "what did you eat?" reminder must not fire any more.
    verify(
      () => h.notifications.rescheduleDailyReminder(
        mealLoggedToday: true,
        title: any(named: 'title'),
        body: any(named: 'body'),
      ),
    ).called(1);
  });

  testWidgets('undo removes the meal that was just added', (tester) async {
    final h = await pumpQuickAdd(
      tester,
      const QuickAddMealCard(),
      meals: [savedMeal()],
    );

    await tester.tap(find.textContaining('Menemen'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Geri al'));
    await tester.pumpAndSettle();

    expect((await h.meals()).map((m) => m.id), ['old']);
  });

  testWidgets('the undo message goes away by itself', (tester) async {
    await pumpQuickAdd(tester, const QuickAddMealCard(), meals: [savedMeal()]);

    await tester.tap(find.textContaining('Menemen'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();

    expect(find.text('Geri al'), findsNothing);
  });

  testWidgets('a double tap adds the meal once', (tester) async {
    final h = await pumpQuickAdd(
      tester,
      const QuickAddMealCard(),
      meals: [savedMeal()],
    );

    await tester.tap(find.textContaining('Menemen'));
    await tester.tap(find.textContaining('Menemen'));
    await tester.pumpAndSettle();

    expect(await h.meals(), hasLength(2));
  });

  testWidgets('during a fast nothing is saved until the user confirms', (
    tester,
  ) async {
    final start = DateTime.now().subtract(const Duration(hours: 5));
    final h = await pumpQuickAdd(
      tester,
      const QuickAddMealCard(),
      meals: [savedMeal()],
      activeFast: FastingSession(
        id: 'fast',
        userId: quickAddUser,
        startedAt: start,
        targetMinutes: 960,
      ),
    );

    await tester.tap(find.textContaining('Menemen'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(find.text('Kapat'));
    await tester.pumpAndSettle();

    expect(await h.meals(), hasLength(1));
  });

  testWidgets('without earlier meals only typing is offered', (tester) async {
    await pumpQuickAdd(tester, const QuickAddMealCard());

    expect(find.text('Aynısından mı yedin? Dokun, eklensin'), findsNothing);
    await tester.tap(find.text('Ne yedin? Yaz, hesaplayalım'));
    await tester.pumpAndSettle();
    expect(find.byType(MealTextScreen), findsOneWidget);
  });

  testWidgets('a meal can be repeated from its own page', (tester) async {
    final h = await pumpQuickAdd(tester, MealDetailScreen(meal: savedMeal()));

    await tester.tap(find.byTooltip('Tekrar ekle'));
    await tester.pumpAndSettle();

    final meals = await h.meals();
    expect(meals, hasLength(1));
    expect(meals.single.id, isNot('old'));
  });

  testWidgets('a long name does not hide the calories', (tester) async {
    await pumpQuickAdd(
      tester,
      const QuickAddMealCard(),
      meals: [
        savedMeal(name: 'Zeytinyağlı taze fasulye ve bulgur pilavı', kcal: 350),
      ],
    );

    final text = tester.renderObject<RenderParagraph>(find.text(' · 350 kcal'));
    expect(text.didExceedMaxLines, isFalse);
    expect(
      tester.getRect(find.text(' · 350 kcal')).right,
      lessThanOrEqualTo(tester.getRect(find.byType(ActionChip)).right),
    );
  });
}
