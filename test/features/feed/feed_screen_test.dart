import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/config/drift/app_database.dart';
import 'package:nutrilens/core/providers/locale_provider.dart';
import 'package:nutrilens/core/providers/monetization_provider.dart';
import 'package:nutrilens/core/session/app_session.dart';
import 'package:nutrilens/core/theme/app_theme.dart';
import 'package:nutrilens/features/auth/presentation/providers/auth_provider.dart';
import 'package:nutrilens/features/fasting/domain/fasting_session.dart';
import 'package:nutrilens/features/feed/domain/feed_item.dart';
import 'package:nutrilens/features/feed/presentation/providers/feed_provider.dart';
import 'package:nutrilens/features/feed/presentation/screens/feed_screen.dart';
import 'package:nutrilens/features/feed/presentation/widgets/feed_summary_strip.dart';
import 'package:nutrilens/features/feed/presentation/widgets/feed_tile.dart';
import 'package:nutrilens/features/meals/data/datasources/meal_local_datasource.dart';
import 'package:nutrilens/features/meals/domain/entities/meal_entry_entity.dart';
import 'package:nutrilens/features/product/domain/entities/nutriments_entity.dart';
import 'package:nutrilens/features/product/presentation/providers/product_provider.dart';
import 'package:nutrilens/features/water/data/datasources/water_local_datasource.dart';
import 'package:nutrilens/features/water/presentation/widgets/water_card.dart';
import 'package:nutrilens/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

late SharedPreferences _prefs;

Widget wrap(AppDatabase db, {Locale locale = const Locale('tr')}) =>
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        effectiveUserIdProvider.overrideWithValue('user-1'),
        // MealsScreen, mealCloudSyncProvider'ı da watch ediyor; o da
        // currentUserProvider + isPremiumProvider'ı koşulsuz watch eder
        // (meal_provider.dart — `if` kontrolünden ÖNCE ikisi de okunur).
        // Bu ikisi olmadan zincir Supabase/RevenueCat'e uzanır ve testte
        // patlar — bu yüzden burada da kısa devre ediyoruz.
        currentUserProvider.overrideWithValue(null),
        isPremiumProvider.overrideWithValue(false),
        sharedPreferencesProvider.overrideWithValue(_prefs),
      ].cast(),
      child: MaterialApp(
        // context.colors, AppColorsExtension olmayan bir temada debug
        // assert fırlatır (app_colors.dart:311-320) — Task 9'da aynı
        // sebeple eklenmişti, burada da gerekli.
        theme: AppTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: locale,
        home: const FeedScreen(),
      ),
    );

MealEntryEntity meal(String id, DateTime at) => MealEntryEntity(
  id: id,
  userId: 'user-1',
  mealName: 'Mercimek çorbası',
  brand: 'Ev yapımı',
  mealType: MealType.lunch,
  capturedAt: at,
  ingredientsText: 'Mercimek',
  nutriments: const NutrimentsEntity(energyKcal: 400),
  calories: 400,
  aiRawJson: '{}',
);

Future<void> pumpFeed(
  WidgetTester tester,
  AppDatabase db, {
  Size size = const Size(800, 1800),
  Locale locale = const Locale('tr'),
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(wrap(db, locale: locale));
  await tester.pumpAndSettle();
}

void main() {
  late AppDatabase db;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    _prefs = await SharedPreferences.getInstance();
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });
  tearDown(() => db.close());

  testWidgets('su kartı en üstte', (tester) async {
    await pumpFeed(tester, db);

    expect(
      tester.getTopLeft(find.byType(WaterCard)).dy,
      lessThan(tester.getTopLeft(find.byType(FeedSummaryStrip)).dy),
    );
  });

  testWidgets('dünkü öğün Dün başlığı altında', (tester) async {
    final now = DateTime.now();
    final meals = MealLocalDataSourceImpl(db);
    await meals.saveMeal(meal('a', now));
    await meals.saveMeal(
      meal('b', DateTime(now.year, now.month, now.day - 1, 12)),
    );

    await pumpFeed(tester, db);

    expect(find.byType(FeedTile), findsNWidgets(2));
    expect(find.text('Bugün'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Bugün')).dy,
      lessThan(tester.getTopLeft(find.text('Dün')).dy),
    );
  });

  testWidgets('su kaydı akışta tek satır', (tester) async {
    await WaterLocalDataSourceImpl(
      db,
    ).addGlass(userId: 'user-1', now: DateTime.now(), goal: 8);

    await pumpFeed(tester, db);

    expect(find.byType(FeedTile), findsOneWidget);
  });

  testWidgets('30 günde 100 öğünden fazlası da akışta', (tester) async {
    final now = DateTime.now();
    final meals = MealLocalDataSourceImpl(db);
    for (var i = 0; i < 100; i++) {
      await meals.saveMeal(meal('n$i', now));
    }
    await meals.saveMeal(
      meal('old', DateTime(now.year, now.month, now.day - 20, 12)),
    );

    await pumpFeed(tester, db);

    final feed = await ProviderScope.containerOf(
      tester.element(find.byType(FeedScreen)),
    ).read(feedProvider.future);
    expect(feed, hasLength(2));
  });

  testWidgets('aşağı çekince su kartı yeniden okur', (tester) async {
    await pumpFeed(tester, db);
    // Written behind the providers' back, like midnight passing.
    await WaterLocalDataSourceImpl(
      db,
    ).addGlass(userId: 'user-1', now: DateTime.now(), goal: 8);

    await tester.fling(
      find.byType(CustomScrollView),
      const Offset(0, 600),
      1000,
    );
    await tester.pumpAndSettle();

    // The card itself, not the feed row below it.
    expect(
      find.descendant(
        of: find.byType(WaterCard),
        matching: find.textContaining('1 / '),
      ),
      findsOneWidget,
    );
  });

  // The fasting card counts live; a frozen copy under it would disagree.
  testWidgets('aktif oruç satırında donmuş süre yok', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        locale: const Locale('tr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: FeedTile(
            item: FastingFeedItem(
              FastingSession(
                id: 'a',
                userId: 'user-1',
                startedAt: DateTime.now().subtract(const Duration(hours: 2)),
                targetMinutes: 960,
              ),
              DateTime.now(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Geçen'), findsNothing);
  });

  testWidgets('veri yokken boş durum', (tester) async {
    await pumpFeed(tester, db);

    expect(find.textContaining('Bugün henüz bir şey yok'), findsOneWidget);
  });

  testWidgets('bağlı değilken yakılan yerine bağla', (tester) async {
    await pumpFeed(tester, db);

    expect(find.byKey(const ValueKey('activity-connect-btn')), findsOneWidget);
    // Health access has to be named where it is asked for (App Store 2.5.1).
    expect(find.textContaining('salt okuma'), findsOneWidget);
  });

  testWidgets('Arapça 320 pt taşmaz', (tester) async {
    await MealLocalDataSourceImpl(db).saveMeal(meal('a', DateTime.now()));

    await pumpFeed(
      tester,
      db,
      size: const Size(320, 1800),
      locale: const Locale('ar'),
    );

    expect(tester.takeException(), isNull);
  });
}
