import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nutrilens/config/drift/app_database.dart';
import 'package:nutrilens/core/analytics/analytics_event.dart';
import 'package:nutrilens/core/analytics/analytics_provider.dart';
import 'package:nutrilens/core/providers/locale_provider.dart';
import 'package:nutrilens/core/services/notification_service.dart';
import 'package:nutrilens/core/session/app_session.dart';
import 'package:nutrilens/features/breathing/data/breathing_local_datasource.dart';
import 'package:nutrilens/features/breathing/presentation/providers/breathing_provider.dart';
import 'package:nutrilens/features/product/presentation/providers/product_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../water/water_widget_harness.dart'
    show MockNotificationService, RecordingAnalytics;

const _copy = (title: 't', body: 'b');

void main() {
  late AppDatabase db;
  late BreathingLocalDataSource store;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    store = BreathingLocalDataSource(db);
  });
  tearDown(() => db.close());

  group('kayıt', () {
    test('setler gün ve kullanıcı başına sayılır', () async {
      expect(await store.setsOn('u', '2027-01-01'), 0);
      expect(await store.addSet('u', '2027-01-01'), 1);
      expect(await store.addSet('u', '2027-01-01'), 2);
      await store.addSet('u', '2027-01-02');
      await store.addSet('v', '2027-01-01');

      expect(await store.setsOn('u', '2027-01-01'), 2);
      expect(await store.countDays('u'), 2);
    });

    test('misafir kaydı taşınır, çakışmada hesabınki kalır', () async {
      await store.addSet('guest', 'd1');
      await store.addSet('guest', 'd2');
      await store.addSet('guest', 'd2');
      await store.addSet('u', 'd2');

      await store.reassignOwner(fromUserId: 'guest', toUserId: 'u');

      expect(await store.setsOn('u', 'd1'), 1);
      expect(await store.setsOn('u', 'd2'), 1);
      expect(await store.countDays('guest'), 0);
    });
  });

  group('denetleyici', () {
    late MockNotificationService notifications;
    late RecordingAnalytics analytics;
    late ProviderContainer container;

    setUpAll(() => registerFallbackValue(<DateTime>[]));

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      notifications = MockNotificationService();
      analytics = RecordingAnalytics();
      when(
        () => notifications.cancelBreathingReminders(),
      ).thenAnswer((_) async {});
      when(
        () => notifications.requestPermission(),
      ).thenAnswer((_) async => true);
      when(
        () => notifications.rescheduleBreathingReminders(
          times: any(named: 'times'),
          title: any(named: 'title'),
          body: any(named: 'body'),
        ),
      ).thenAnswer((_) async {});
      container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          sharedPreferencesProvider.overrideWithValue(prefs),
          effectiveUserIdProvider.overrideWithValue('u'),
          notificationServiceProvider.overrideWithValue(notifications),
          analyticsServiceProvider.overrideWithValue(analytics),
          breathingClockProvider.overrideWithValue(
            () => DateTime(2027, 1, 1, 12),
          ),
        ],
      );
      addTearDown(container.dispose);
    });

    BreathingController controller() =>
        container.read(breathingControllerProvider);

    List<DateTime> lastTimes() =>
        verify(
              () => notifications.rescheduleBreathingReminders(
                times: captureAny(named: 'times'),
                title: 't',
                body: 'b',
              ),
            ).captured.last
            as List<DateTime>;

    test('hatırlatma varsayılan kapalı, set sayılır', () async {
      await controller().completeSet(_copy);

      expect(await container.read(breathingTodayProvider.future), 1);
      // The method says why someone breathes, so it must not be sent.
      expect(analytics.props[FunnelEvents.breathingSetCompleted], isEmpty);
      verify(() => notifications.cancelBreathingReminders()).called(1);
    });

    test('hedef dolunca bugünkü hatırlatma kalkar', () async {
      await controller().setGoal(2, _copy);
      await controller().setReminderEnabled(true, _copy);
      expect(lastTimes().first.day, 1);

      await controller().completeSet(_copy);
      expect(lastTimes().first.day, 1);
      await controller().completeSet(_copy);
      expect(lastTimes().first.day, 2);
    });

    test('izin verilmezse açılmaz', () async {
      when(
        () => notifications.requestPermission(),
      ).thenAnswer((_) async => false);

      expect(await controller().setReminderEnabled(true, _copy), isFalse);
      expect(container.read(breathingSettingsProvider).reminderEnabled, false);
    });

    test('saat değişince yeniden kurulur', () async {
      await controller().setReminderEnabled(true, _copy);
      await controller().setReminderMinute(21 * 60 + 15, _copy);
      expect(lastTimes().first, DateTime(2027, 1, 1, 21, 15));
    });

    test('bildirim hatası seti kaybettirmez', () async {
      when(
        () => notifications.cancelBreathingReminders(),
      ).thenThrow(Exception('plugin'));
      await controller().completeSet(_copy);
      expect(await container.read(breathingTodayProvider.future), 1);
    });
  });
}
