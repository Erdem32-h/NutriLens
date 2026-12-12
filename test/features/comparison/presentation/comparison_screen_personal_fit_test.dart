// Karşılaştırma ekranındaki "Senin için" satırı: öncelik varsa iki ürünün
// kişisel puanı yan yana ve premium kilidinin dışında; öncelik yoksa satır yok.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nutrilens/core/providers/locale_provider.dart';
import 'package:nutrilens/core/providers/monetization_provider.dart';
import 'package:nutrilens/core/theme/app_theme.dart';
import 'package:nutrilens/core/widgets/premium_blur_gate.dart';
import 'package:nutrilens/features/comparison/presentation/providers/comparison_provider.dart';
import 'package:nutrilens/features/comparison/presentation/screens/comparison_screen.dart';
import 'package:nutrilens/features/product/domain/entities/nutriments_entity.dart';
import 'package:nutrilens/features/product/domain/entities/product_entity.dart';
import 'package:nutrilens/l10n/generated/app_localizations.dart';

const _a = ProductEntity(
  barcode: '111',
  productName: 'Ürün A',
  nutriments: NutrimentsEntity(sugars: 2),
);
const _b = ProductEntity(
  barcode: '222',
  productName: 'Ürün B',
  ingredientsText: 'şeker, süt tozu, soya lesitini',
  nutriments: NutrimentsEntity(sugars: 30),
);

Future<void> _pump(WidgetTester tester, Map<String, Object> prefs) async {
  SharedPreferences.setMockInitialValues(prefs);
  final sp = await SharedPreferences.getInstance();
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(sp),
        isPremiumProvider.overrideWithValue(false),
        comparisonProvider((
          barcodeA: '111',
          barcodeB: '222',
        )).overrideWith((ref) async => (a: _a, b: _b)),
      ].cast(),
      child: MaterialApp(
        theme: AppTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('tr'),
        home: const ComparisonScreen(barcodeA: '111', barcodeB: '222'),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('öncelik varsa Senin için satırı puanlarla görünür', (
    tester,
  ) async {
    await _pump(tester, {
      'personal_priorities': ['lowSugar'],
    });

    final label = find.text('Senin için');
    expect(label, findsOneWidget);
    // Other rows (e.g. additives) can also read "0": look only inside the
    // row that carries the label.
    final row = find.ancestor(of: label, matching: find.byType(Row)).first;
    expect(
      find.descendant(of: row, matching: find.text('100')),
      findsOneWidget,
    );
    expect(find.descendant(of: row, matching: find.text('0')), findsOneWidget);
  });

  testWidgets('Senin için satırı premium kilidinin dışında', (tester) async {
    await _pump(tester, {
      'personal_priorities': ['lowSugar'],
    });

    expect(
      find.ancestor(
        of: find.text('Senin için'),
        matching: find.byType(PremiumBlurGate),
      ),
      findsNothing,
    );
  });

  testWidgets('öncelik ve filtre yoksa satır yok', (tester) async {
    await _pump(tester, {});
    expect(find.text('Senin için'), findsNothing);
  });

  testWidgets('✕ alan ürünün altında sebep yazar, kilidin dışında', (
    tester,
  ) async {
    await _pump(tester, {
      'personal_priorities': ['lowSugar'],
      'health_filters_allergens': ['lactose', 'soy'],
    });

    expect(find.text('✕'), findsOneWidget);
    final reason = find.text('İçeriyor: Laktoz\nİçeriyor: Soya');
    expect(reason, findsOneWidget);
    expect(
      find.ancestor(of: reason, matching: find.byType(PremiumBlurGate)),
      findsNothing,
    );
    // Under product B's column, not A's.
    expect(tester.getCenter(reason).dx, greaterThan(400));
  });

  testWidgets('çakışma yoksa sebep satırı yok', (tester) async {
    await _pump(tester, {
      'personal_priorities': ['lowSugar'],
    });
    expect(find.textContaining('İçeriyor'), findsNothing);
  });
}
