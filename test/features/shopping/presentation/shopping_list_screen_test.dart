import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nutrilens/config/drift/app_database.dart';
import 'package:nutrilens/core/providers/locale_provider.dart';
import 'package:nutrilens/core/services/alternative_ranker.dart';
import 'package:nutrilens/core/services/personal_fit_calculator.dart';
import 'package:nutrilens/core/theme/app_theme.dart';
import 'package:nutrilens/features/product/domain/entities/nutriments_entity.dart';
import 'package:nutrilens/features/product/domain/entities/product_entity.dart';
import 'package:nutrilens/features/product/presentation/providers/product_provider.dart';
import 'package:nutrilens/features/shopping/presentation/providers/shopping_list_provider.dart';
import 'package:nutrilens/features/shopping/presentation/screens/shopping_list_screen.dart';
import 'package:nutrilens/l10n/generated/app_localizations.dart';

void main() {
  late AppDatabase db;
  late SharedPreferences prefs;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    SharedPreferences.setMockInitialValues({
      'personal_priorities': ['lowSugar'],
    });
    prefs = await SharedPreferences.getInstance();
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets(
    'adding "süt" shows top-3 category suggestions and swapping binds product',
    (tester) async {
      const milkProduct = ProductEntity(
        barcode: '8690000000001',
        productName: 'Organik Süt',
        category: 'sut',
        hpScore: 88,
        nutriments: NutrimentsEntity(sugars: 4.5),
      );
      const rankedMilk = RankedAlternative(
        product: milkProduct,
        fit: PersonalFit(
          level: FitLevel.good,
          score: 100,
          reasons: [
            FitReason(
              criterion: FitCriterion.lowSugar,
              signal: FitSignal.green,
              value: 4.5,
            ),
          ],
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            sharedPreferencesProvider.overrideWithValue(prefs),
            categoryRecommendationsProvider(
              'sut',
            ).overrideWith((_) async => [rankedMilk]),
          ].cast(),
          child: MaterialApp(
            theme: AppTheme.light,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('tr'),
            home: const ShoppingListScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Alışveriş listen boş'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('shopping_add_input')),
        'süt',
      );
      await tester.tap(find.byKey(const Key('shopping_add_btn')));
      await tester.pumpAndSettle();

      // Free-text item + its top suggestion appear
      expect(find.text('süt'), findsOneWidget);
      expect(find.text('Organik Süt'), findsOneWidget);

      // Pick suggestion -> item binds to Organik Süt and shows average HP score
      await tester.tap(find.text('Seç'));
      await tester.pumpAndSettle();

      expect(find.text('Ortalama HP Puanı'), findsOneWidget);
      final rows = await db.select(db.shoppingListItems).get();
      expect(rows.single.barcode, '8690000000001');
      expect(rows.single.freeText, 'Organik Süt');

      // Dispose ProviderScope & flush Drift QueryStream's cancel timer cleanly.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    },
  );
}
