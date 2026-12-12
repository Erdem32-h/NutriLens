// Protein yüksekse bu kötü haber değildir: "KRİTİK" ve turuncu/kırmızı
// yalnız sınırlanması gereken besinler içindir.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nutrilens/core/theme/app_theme.dart';
import 'package:nutrilens/core/theme/app_colors.dart';
import 'package:nutrilens/features/product/domain/entities/nutriments_entity.dart';
import 'package:nutrilens/features/product/presentation/widgets/bento_nutrition_grid.dart';
import 'package:nutrilens/l10n/generated/app_localizations.dart';

Future<void> _pump(WidgetTester tester, NutrimentsEntity n) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('tr'),
      home: Scaffold(
        body: SingleChildScrollView(child: BentoNutritionGrid(nutriments: n)),
      ),
    ),
  );
}

void main() {
  for (final grams in [25.0, 45.0]) {
    testWidgets('$grams g protein uyarı rengiyle gösterilmez', (tester) async {
      await _pump(tester, NutrimentsEntity(energyKcal: 100, proteins: grams));

      expect(find.text('KRİTİK'), findsNothing);
      expect(find.text('ÇOK YÜKSEK'), findsNothing);
      final label = tester.widget<Text>(find.text('YÜKSEK'));
      final colors = tester.element(find.text('YÜKSEK')).colors;
      expect(label.style!.color, colors.gaugeColor(1));
    });
  }

  testWidgets('düşük protein "iyi" yeşiliyle gösterilmez', (tester) async {
    await _pump(
      tester,
      const NutrimentsEntity(energyKcal: 100, fat: 60, sugars: 20, proteins: 2),
    );

    final colors = tester.element(find.byType(BentoNutritionGrid)).colors;
    // Doymuş yağ ve tuz da boş olduğu için DÜŞÜK; protein son karttır.
    final label = tester.widget<Text>(find.text('DÜŞÜK').last);
    expect(label.style!.color, colors.textMuted);
  });

  testWidgets('yağ için uyarı seviyesi korunur', (tester) async {
    await _pump(tester, const NutrimentsEntity(energyKcal: 100, fat: 40));
    expect(find.text('KRİTİK'), findsOneWidget);
  });
}
