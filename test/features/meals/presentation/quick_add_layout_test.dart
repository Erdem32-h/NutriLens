import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/core/services/anthropic_ai_service.dart';
import 'package:nutrilens/features/meals/presentation/screens/meal_text_screen.dart';
import 'package:nutrilens/features/meals/presentation/widgets/add_product_to_diary_button.dart';
import 'package:nutrilens/features/meals/presentation/widgets/quick_add_meal_card.dart';
import 'package:nutrilens/features/product/domain/entities/nutriments_entity.dart';
import 'package:nutrilens/features/product/domain/entities/product_entity.dart';
import 'package:nutrilens/l10n/generated/app_localizations.dart';

import 'quick_add_harness.dart';

/// A small phone with enlarged text: an overflow fails the test by itself.
void main() {
  for (final locale in AppLocalizations.supportedLocales) {
    final l10n = lookupAppLocalizations(locale);
    Widget small(Widget child) => Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: const TextScaler.linear(1.4)),
        child: child,
      ),
    );

    testWidgets('$locale: quick add card fits a small phone', (tester) async {
      await pumpQuickAdd(
        tester,
        small(const SingleChildScrollView(child: QuickAddMealCard())),
        meals: [
          savedMeal(name: 'Zeytinyağlı taze fasulye ve yanında bulgur pilavı'),
          savedMeal(id: 'b', name: 'Menemen'),
        ],
        locale: locale,
        size: const Size(320, 568),
      );
      expect(find.text(l10n.quickAddTextAction), findsOneWidget);
    });

    testWidgets('$locale: typed estimate fits a small phone', (tester) async {
      await pumpQuickAdd(
        tester,
        small(const MealTextScreen()),
        gemini: FakeTextGemini(
          () async => const RecalcResult(
            portionGrams: 180,
            nutriments: NutrimentsEntity(energyKcal: 260, proteins: 16),
          ),
        ),
        locale: locale,
        size: const Size(320, 568),
      );
      await tester.enterText(find.byType(TextField), '2 x');
      await tester.pump();
      await tester.ensureVisible(find.text(l10n.mealTextCalculate));
      await tester.tap(find.text(l10n.mealTextCalculate));
      await tester.pumpAndSettle();
      expect(find.text(l10n.saveToMeals), findsOneWidget);
    });

    testWidgets('$locale: amount sheet fits a small phone', (tester) async {
      await pumpQuickAdd(
        tester,
        small(
          const AddProductToDiaryButton(
            product: ProductEntity(
              barcode: '1',
              nutriments: NutrimentsEntity(energyKcal: 400),
            ),
          ),
        ),
        locale: locale,
        size: const Size(320, 568),
      );
      await tester.tap(find.text(l10n.productAddToDiary));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '0');
      await tester.pumpAndSettle();
      expect(find.text(l10n.productAmountInvalid), findsOneWidget);
    });
  }
}
