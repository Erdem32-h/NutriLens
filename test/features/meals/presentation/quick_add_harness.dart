import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nutrilens/config/drift/app_database.dart';
import 'package:nutrilens/core/analytics/analytics_provider.dart';
import 'package:nutrilens/core/providers/locale_provider.dart';
import 'package:nutrilens/core/providers/monetization_provider.dart';
import 'package:nutrilens/core/services/anthropic_ai_service.dart';
import 'package:nutrilens/core/services/gemini_ai_service.dart';
import 'package:nutrilens/core/services/notification_service.dart';
import 'package:nutrilens/core/session/app_session.dart';
import 'package:nutrilens/core/theme/app_theme.dart';
import 'package:nutrilens/features/fasting/domain/fasting_session.dart';
import 'package:nutrilens/features/fasting/presentation/providers/fasting_provider.dart';
import 'package:nutrilens/features/meals/domain/entities/meal_entry_entity.dart';
import 'package:nutrilens/features/meals/presentation/providers/meal_provider.dart';
import 'package:nutrilens/features/product/domain/entities/nutriments_entity.dart';
import 'package:nutrilens/features/product/presentation/providers/product_provider.dart';
import 'package:nutrilens/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../water/water_widget_harness.dart';

const quickAddUser = 'user-1';

class _MockSupabase extends Mock implements SupabaseClient {}

/// Answers the text estimate with [reply]; records what it was asked.
class FakeTextGemini extends GeminiAiService {
  FakeTextGemini(this.reply) : super(_MockSupabase());

  Future<RecalcResult?> Function() reply;
  final requests = <({String text, String? note})>[];

  @override
  Future<RecalcResult?> recalculateMeal({
    required String ingredientsText,
    String? portionNote,
    required String deviceHash,
  }) {
    requests.add((text: ingredientsText, note: portionNote));
    return reply();
  }
}

class QuickAddHarness {
  QuickAddHarness(this.container, this.analytics, this.notifications);

  final ProviderContainer container;
  final RecordingAnalytics analytics;
  final MockNotificationService notifications;

  Future<List<MealEntryEntity>> meals() => container
      .read(mealLocalDataSourceProvider)
      .getMeals(userId: quickAddUser);
}

MealEntryEntity savedMeal({
  String id = 'old',
  String name = 'Menemen',
  double kcal = 320,
}) => MealEntryEntity(
  id: id,
  userId: quickAddUser,
  mealName: name,
  mealType: MealType.breakfast,
  capturedAt: DateTime.now().subtract(const Duration(days: 2)),
  ingredientsText: 'yumurta, domates',
  nutriments: NutrimentsEntity(energyKcal: kcal),
  calories: kcal,
  portionGrams: 250,
);

Future<QuickAddHarness> pumpQuickAdd(
  WidgetTester tester,
  Widget child, {
  List<MealEntryEntity> meals = const [],
  GeminiAiService? gemini,
  FastingSession? activeFast,
  Locale locale = const Locale('tr'),
  Size size = const Size(430, 900),
  List<Override> overrides = const [],
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final db = AppDatabase.forTesting(NativeDatabase.memory());
  addTearDown(db.close);

  final notifications = MockNotificationService();
  when(() => notifications.cancelFastingTarget()).thenAnswer((_) async {});
  when(
    () => notifications.rescheduleDailyReminder(
      mealLoggedToday: any(named: 'mealLoggedToday'),
      title: any(named: 'title'),
      body: any(named: 'body'),
    ),
  ).thenAnswer((_) async {});
  final analytics = RecordingAnalytics();

  final container = ProviderContainer(
    overrides: [
      appDatabaseProvider.overrideWithValue(db),
      sharedPreferencesProvider.overrideWithValue(prefs),
      effectiveUserIdProvider.overrideWithValue(quickAddUser),
      isPremiumProvider.overrideWithValue(false),
      notificationServiceProvider.overrideWithValue(notifications),
      analyticsServiceProvider.overrideWithValue(analytics),
      if (gemini != null) geminiAiServiceProvider.overrideWithValue(gemini),
      if (activeFast != null)
        activeFastProvider.overrideWith((ref) async => activeFast),
      ...overrides,
    ],
  );
  addTearDown(container.dispose);
  for (final meal in meals) {
    await container.read(mealLocalDataSourceProvider).saveMeal(meal);
  }

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.light,
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: child),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return QuickAddHarness(container, analytics, notifications);
}
