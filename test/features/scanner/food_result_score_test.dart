import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:image/image.dart' as img;
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:nutrilens/config/drift/app_database.dart';
import 'package:nutrilens/core/providers/locale_provider.dart';
import 'package:nutrilens/core/providers/monetization_provider.dart';
import 'package:nutrilens/core/services/anthropic_ai_service.dart';
import 'package:nutrilens/core/services/gemini_ai_service.dart';
import 'package:nutrilens/core/session/app_session.dart';
import 'package:nutrilens/core/theme/app_colors.dart';
import 'package:nutrilens/features/meals/domain/entities/meal_entry_entity.dart';
import 'package:nutrilens/features/meals/presentation/providers/meal_provider.dart';
import 'package:nutrilens/features/product/domain/entities/nutriments_entity.dart';
import 'package:nutrilens/features/product/presentation/providers/product_provider.dart';
import 'package:nutrilens/features/product/presentation/widgets/health_score_bar.dart';
import 'package:nutrilens/features/scanner/presentation/screens/food_result_screen.dart';
import 'package:nutrilens/l10n/generated/app_localizations.dart';

/// The score on the result screen and the one stored with the meal must be the
/// same number. They used to come from two formulas: the screen's own copy had
/// no ingredient penalty and could not go below 60, so a fast-food menu read
/// "İyi" on screen and landed in the diary as "Kötü".

class _MockSupabaseClient extends Mock implements SupabaseClient {}

const _userId = 'score-test-user';

/// Portion totals, the way the meal prompt returns them.
const _burgerMenu = MealAnalysisResult(
  foodName: 'Hamburger menü',
  portionGrams: 600,
  nutriments: NutrimentsEntity(
    energyKcal: 1200,
    sugars: 48,
    salt: 3.6,
    saturatedFat: 15,
    fiber: 6,
    proteins: 30,
  ),
  ingredientsText: 'Buğday unu, dana köfte, peynir, patates, kola, şeker',
  confidence: 0.9,
  description: 'test',
  rawJson: '{}',
);

class _BurgerGemini extends GeminiAiService {
  _BurgerGemini() : super(_MockSupabaseClient());

  @override
  Future<MealAnalysisResult> analyzeMeal(
    String base64Image, {
    String languageCode = 'tr',
    required String deviceHash,
  }) async => _burgerMenu;

  /// The user corrected the photo guess: it was a lentil salad.
  @override
  Future<RecalcResult?> recalculateMeal({
    required String ingredientsText,
    String? portionNote,
    required String deviceHash,
  }) async => const RecalcResult(
    portionGrams: 300,
    nutriments: NutrimentsEntity(
      energyKcal: 330,
      sugars: 6,
      salt: 0.6,
      saturatedFat: 1.5,
      fiber: 18,
      proteins: 24,
    ),
  );
}

/// Image prep runs in a real isolate and saving touches the file system, so
/// both need real time (same pattern as food_result_metrics_trigger_test).
Future<void> _drain(WidgetTester tester, bool Function() done) async {
  final deadline = DateTime.now().add(const Duration(seconds: 15));
  while (!done() && DateTime.now().isBefore(deadline)) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump();
  }
}

void main() {
  const pathProvider = MethodChannel('plugins.flutter.io/path_provider');

  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger
        .setMockMethodCallHandler(
          pathProvider,
          (_) async => Directory.systemTemp.path,
        );
  });

  tearDown(() {
    TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger
        .setMockMethodCallHandler(pathProvider, null);
  });

  Future<void> openResult(WidgetTester tester) async {
    final image = Uint8List.fromList(
      img.encodeJpg(img.Image(width: 8, height: 8)),
    );
    // Settled: the metrics wizard would otherwise cover the screen on save.
    SharedPreferences.setMockInitialValues({'metrics_prompt_settled': true});
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final router = GoRouter(
      initialLocation: '/base',
      routes: [
        GoRoute(
          path: '/base',
          builder: (_, _) => const Scaffold(body: Text('base')),
        ),
        GoRoute(
          path: '/food-result',
          builder: (_, _) => FoodResultScreen(imageBytes: image),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          geminiAiServiceProvider.overrideWithValue(_BurgerGemini()),
          sharedPreferencesProvider.overrideWithValue(prefs),
          appDatabaseProvider.overrideWithValue(db),
          effectiveUserIdProvider.overrideWithValue(_userId),
          isPremiumProvider.overrideWithValue(false),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          locale: const Locale('tr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: ThemeData(extensions: const [AppColorsExtension.light]),
        ),
      ),
    );
    router.push('/food-result');
    await tester.pump();
    await _drain(tester, () => tester.any(find.text('Öğünlere kaydet')));
  }

  double shownScore(WidgetTester tester) =>
      tester.widget<HealthScoreBar>(find.byType(HealthScoreBar)).hpScore!;

  Future<double?> saveAndReadScore(WidgetTester tester) async {
    final container = ProviderScope.containerOf(
      tester.element(find.byType(FoodResultScreen)),
    );

    await tester.tap(find.text('Öğünlere kaydet'));
    await _drain(tester, () => !tester.any(find.byType(FoodResultScreen)));
    await tester.pump(const Duration(milliseconds: 500));

    final meals = await tester.runAsync<List<MealEntryEntity>>(
      () =>
          container.read(mealLocalDataSourceProvider).getMeals(userId: _userId),
    );
    expect(meals, hasLength(1));
    return meals!.single.hpScore;
  }

  testWidgets('ekrandaki puan kaydedilen puanla aynı', (tester) async {
    await openResult(tester);
    final shown = shownScore(tester);

    expect(await saveAndReadScore(tester), shown);
  });

  testWidgets('yeniden hesaplama puanı da günceller', (tester) async {
    await openResult(tester);
    final before = shownScore(tester);

    await tester.enterText(
      find.widgetWithText(
        TextField,
        'Buğday unu, dana köfte, peynir, patates, kola, şeker',
      ),
      'Mercimek, domates, salatalık, zeytinyağı',
    );
    final button = find.text('Yeniden Hesapla');
    await tester.ensureVisible(button);
    await tester.pump();
    await tester.tap(button);
    await _drain(tester, () => shownScore(tester) != before);

    final after = shownScore(tester);
    expect(after, greaterThan(before));
    expect(await saveAndReadScore(tester), after);
  });
}
