import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:nutrilens/config/drift/app_database.dart';
import 'package:nutrilens/core/theme/app_theme.dart';
import 'package:nutrilens/features/product/domain/entities/nutriments_entity.dart';
import 'package:nutrilens/features/product/domain/entities/product_entity.dart';
import 'package:nutrilens/features/product/presentation/providers/product_provider.dart';
import 'package:nutrilens/features/product/presentation/widgets/ingredient_change_banner.dart';
import 'package:nutrilens/l10n/generated/app_localizations.dart';

void main() {
  late AppDatabase db;

  setUpAll(() async {
    await initializeDateFormatting('tr');
  });

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets(
    'shows banner on sugar & allergen change and clears after confirm',
    (tester) async {
      await db
          .into(db.productSnapshots)
          .insert(
            ProductSnapshotsCompanion.insert(
              barcode: '8690000000001',
              takenAt: Value(DateTime.utc(2026, 12, 1)),
              ingredientsText: const Value('su, kakao, şeker'),
              sugars: const Value(10.0),
              allergensTags: const Value('[]'),
              additivesTags: const Value('[]'),
            ),
          );

      const updatedProduct = ProductEntity(
        barcode: '8690000000001',
        productName: 'Test Çikolata',
        ingredientsText: 'su, kakao, şeker, süt tozu',
        allergensTags: ['en:milk'],
        nutriments: NutrimentsEntity(sugars: 18.0),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(db)].cast(),
          child: MaterialApp(
            theme: AppTheme.light,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('tr'),
            home: const Scaffold(
              body: IngredientChangeBanner(product: updatedProduct),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('İçerik değişmiş olabilir'), findsOneWidget);
      expect(find.textContaining('Yeni alerjen: milk'), findsOneWidget);
      expect(find.textContaining('Şeker arttı'), findsOneWidget);

      // Confirming updates baseline snapshot and hides the banner
      await tester.tap(find.byKey(const Key('ingredient_change_ack_btn')));
      await tester.pumpAndSettle();

      expect(find.text('İçerik değişmiş olabilir'), findsNothing);
      final saved = await db.select(db.productSnapshots).getSingle();
      expect(saved.sugars, 18.0);
    },
  );
}
