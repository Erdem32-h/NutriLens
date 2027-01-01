import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/core/theme/app_theme.dart';
import 'package:nutrilens/features/app_shell/widgets/nutrilens_nav_bar.dart';

void main() {
  testWidgets('dört sekme var, tarama düğmesi yok', (tester) async {
    final taps = <int>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          bottomNavigationBar: NutriLensNavBar(
            currentIndex: 0,
            onTap: taps.add,
            mealsLabel: 'Akışım',
            productsLabel: 'Ürünler',
            trendsLabel: 'Trendler',
            profileLabel: 'Profil',
          ),
        ),
      ),
    );

    for (final label in ['Akışım', 'Ürünler', 'Trendler', 'Profil']) {
      await tester.tap(find.text(label));
    }

    expect(taps, [0, 1, 2, 3]);
    expect(find.byIcon(Icons.qr_code_scanner_rounded), findsNothing);
  });
}
