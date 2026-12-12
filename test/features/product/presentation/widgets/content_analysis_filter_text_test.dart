// İçerik Analizi listesindeki kişisel filtre uyarıları: diyet adı "içerir"
// diye yazılmaz, gluten iki listede seçili olsa da bir kez çıkar.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nutrilens/core/providers/locale_provider.dart';
import 'package:nutrilens/core/theme/app_theme.dart';
import 'package:nutrilens/features/additive/presentation/providers/additive_provider.dart';
import 'package:nutrilens/features/product/domain/entities/nutriments_entity.dart';
import 'package:nutrilens/features/product/domain/entities/product_entity.dart';
import 'package:nutrilens/features/product/presentation/widgets/content_analysis_section.dart';
import 'package:nutrilens/l10n/generated/app_localizations.dart';

Future<void> _pump(
  WidgetTester tester,
  Map<String, Object> prefs,
  String ingredients,
) async {
  SharedPreferences.setMockInitialValues(prefs);
  final sp = await SharedPreferences.getInstance();
  final product = ProductEntity(
    barcode: '1',
    ingredientsText: ingredients,
    nutriments: const NutrimentsEntity(),
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(sp),
        additiveEntitiesByCodesProvider(
          product.additivesTags,
        ).overrideWith((ref) async => []),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('tr'),
        home: Scaffold(
          body: SingleChildScrollView(
            child: ContentAnalysisSection(product: product),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('vegan çakışması "uygun değil" diye yazılır', (tester) async {
    await _pump(tester, {
      'health_filters_diets': ['vegan'],
    }, 'şeker, süt tozu');

    expect(find.text('Vegan: uygun değil'), findsOneWidget);
    expect(find.text('"Vegan" içerir.'), findsNothing);
  });

  testWidgets('gluten iki listede seçiliyse bir kez yazılır', (tester) async {
    await _pump(tester, {
      'health_filters_allergens': ['gluten'],
      'health_filters_diets': ['gluten'],
    }, 'buğday unu');

    expect(find.text('İçeriyor: Gluten'), findsOneWidget);
  });
}
