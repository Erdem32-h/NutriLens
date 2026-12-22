// The portion and accuracy badges sat in a Row and ran off a 360 dp phone in
// Spanish, Portuguese and Arabic.
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nutrilens/config/drift/app_database.dart';
import 'package:nutrilens/core/providers/locale_provider.dart';
import 'package:nutrilens/core/providers/monetization_provider.dart';
import 'package:nutrilens/core/services/anthropic_ai_service.dart';
import 'package:nutrilens/core/services/gemini_ai_service.dart';
import 'package:nutrilens/core/theme/app_colors.dart';
import 'package:nutrilens/features/product/domain/entities/nutriments_entity.dart';
import 'package:nutrilens/features/product/presentation/providers/product_provider.dart';
import 'package:nutrilens/features/profile/presentation/providers/user_metrics_provider.dart';
import 'package:nutrilens/features/scanner/presentation/screens/food_result_screen.dart';
import 'package:nutrilens/l10n/generated/app_localizations.dart';

class _MockGemini extends Mock implements GeminiAiService {}

void main() {
  testWidgets('both badges stay on a narrow screen', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final gemini = _MockGemini();
    when(
      () => gemini.analyzeMeal(
        any(),
        languageCode: any(named: 'languageCode'),
        deviceHash: any(named: 'deviceHash'),
      ),
    ).thenAnswer(
      (_) async => const MealAnalysisResult(
        foodName: 'Sopa',
        portionGrams: 350,
        nutriments: NutrimentsEntity(),
        confidence: 0.82,
        description: 'test',
        rawJson: '{}',
      ),
    );
    final image = Uint8List.fromList(
      img.encodeJpg(img.Image(width: 8, height: 8)),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          geminiAiServiceProvider.overrideWithValue(gemini),
          sharedPreferencesProvider.overrideWithValue(prefs),
          appDatabaseProvider.overrideWith((ref) {
            final db = AppDatabase.forTesting(NativeDatabase.memory());
            ref.onDispose(db.close);
            return db;
          }),
          userMetricsProvider.overrideWith((ref) async => null),
          isPremiumProvider.overrideWithValue(false),
        ],
        child: MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: ThemeData(extensions: const [AppColorsExtension.light]),
          home: FoodResultScreen(imageBytes: image),
        ),
      ),
    );

    final portion = find.textContaining('Porción estimada');
    final accuracy = find.textContaining('Precisión estimada');
    for (var i = 0; i < 500 && accuracy.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    // The test font is far wider than the real one, so other rows may report
    // overflow here; only the badges' position is asserted.
    while (tester.takeException() != null) {}

    expect(portion, findsOneWidget);
    expect(accuracy, findsOneWidget);
    // Start-aligned like the rest of the column: 24 margin + 12 padding.
    expect(tester.getTopLeft(portion).dx, 36);
    expect(tester.getTopRight(portion).dx, lessThanOrEqualTo(360));
    expect(tester.getTopRight(accuracy).dx, lessThanOrEqualTo(360));
  });
}
