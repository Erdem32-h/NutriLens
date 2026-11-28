import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/features/share/domain/share_caption.dart';
import 'package:nutrilens/features/share/presentation/widgets/counterfeit_share_card.dart';

void main() {
  testWidgets('renders official counterfeit record details and footer', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: CounterfeitShareCard(
              title: 'Taklit / Tağşiş Kaydı',
              brandName: 'Örnek Zeytinyağı',
              violationType: 'Tohum Yağı Karıştırılması',
              violationDetail: 'Bitkisel yağ tespiti.',
              province: 'İzmir',
              detectionDateText: '12.11.2026',
              sourceLabel: 'T.C. Tarım ve Orman Bakanlığı',
              footer: 'NutriLens ile tarandı',
            ),
          ),
        ),
      ),
    );

    expect(find.text('Taklit / Tağşiş Kaydı'), findsOneWidget);
    expect(find.text('Örnek Zeytinyağı'), findsOneWidget);
    expect(find.text('Tohum Yağı Karıştırılması'), findsOneWidget);
    expect(find.text('İzmir'), findsOneWidget);
    expect(find.text('12.11.2026'), findsOneWidget);
    expect(find.text('T.C. Tarım ve Orman Bakanlığı'), findsOneWidget);
    expect(find.text('NutriLens ile tarandı'), findsOneWidget);
  });

  test('ShareCaption.forCounterfeit builds factual caption with store url', () {
    final caption = ShareCaption.forCounterfeit(
      brandName: 'Örnek Marka',
      violationType: 'Tağşiş',
      sourceLabel: 'Kaynak: T.C. Tarım ve Orman Bakanlığı',
      checkedLabel: 'NutriLens ile tarandı',
      storeUrl:
          'https://play.google.com/store/apps/details?id=com.nutrilensapp.android',
    );
    expect(
      caption,
      'Örnek Marka — Tağşiş · Kaynak: T.C. Tarım ve Orman Bakanlığı · '
      'NutriLens ile tarandı · '
      'https://play.google.com/store/apps/details?id=com.nutrilensapp.android',
    );
  });
}
