import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nutrilens/config/drift/app_database.dart';
import 'package:nutrilens/core/analytics/analytics_provider.dart';
import 'package:nutrilens/core/providers/monetization_provider.dart';
import 'package:nutrilens/core/services/home_widget_service.dart';
import 'package:nutrilens/features/meals/data/services/meal_sync_service.dart';
import 'package:nutrilens/features/meals/domain/entities/meal_entry_entity.dart';
import 'package:nutrilens/features/meals/presentation/providers/meal_logger.dart';
import 'package:nutrilens/features/meals/presentation/providers/meal_provider.dart';
import 'package:nutrilens/features/product/presentation/providers/product_provider.dart';

import '../../water/water_widget_harness.dart';

class _MockSync extends Mock implements MealSyncService {}

class _MockHomeWidget extends Mock implements HomeWidgetService {}

void main() {
  final meal = MealEntryEntity(
    id: 'm1',
    userId: 'u1',
    mealName: 'Menemen',
    mealType: MealType.breakfast,
    capturedAt: DateTime(2026, 12, 23, 9),
  );

  test('undo waits for the upload, so the cloud copy cannot come back '
      'after the delete', () async {
    registerFallbackValue(meal);
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final calls = <String>[];
    final upload = Completer<void>();
    final sync = _MockSync();
    when(() => sync.pushMeal(any())).thenAnswer((_) async {
      await upload.future;
      calls.add('uploaded');
    });
    when(
      () => sync.deleteMeal(
        id: any(named: 'id'),
        userId: any(named: 'userId'),
      ),
    ).thenAnswer((_) async => calls.add('deleted'));
    final homeWidget = _MockHomeWidget();
    when(
      () => homeWidget.refresh(userId: any(named: 'userId')),
    ).thenAnswer((_) async {});
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        isPremiumProvider.overrideWithValue(true),
        analyticsServiceProvider.overrideWithValue(RecordingAnalytics()),
        mealSyncServiceProvider.overrideWithValue(sync),
        homeWidgetServiceProvider.overrideWithValue(homeWidget),
      ],
    );
    addTearDown(container.dispose);
    final logger = container.read(mealLoggerProvider);

    await logger.save(meal, source: 'repeat');
    await logger.delete(meal);
    // Gone from the phone at once, whatever the network does.
    expect(
      await container.read(mealLocalDataSourceProvider).getMealById('m1'),
      isNull,
    );

    upload.complete();
    await pumpEventQueue();
    expect(calls, ['uploaded', 'deleted']);
  });
}
