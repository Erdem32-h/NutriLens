import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nutrilens/core/services/notification_service.dart';
import 'package:timezone/timezone.dart' as tz;

class _MockPlugin extends Mock implements FlutterLocalNotificationsPlugin {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    registerFallbackValue(tz.TZDateTime.utc(2026));
    registerFallbackValue(const NotificationDetails());
    registerFallbackValue(AndroidScheduleMode.inexactAllowWhileIdle);
  });

  test('7000-7006 yenilenir, geçmiş saat atlanır', () async {
    final plugin = _MockPlugin();
    when(() => plugin.cancel(id: any(named: 'id'))).thenAnswer((_) async {});
    when(
      () => plugin.zonedSchedule(
        id: any(named: 'id'),
        title: any(named: 'title'),
        body: any(named: 'body'),
        scheduledDate: any(named: 'scheduledDate'),
        notificationDetails: any(named: 'notificationDetails'),
        androidScheduleMode: any(named: 'androidScheduleMode'),
      ),
    ).thenAnswer((_) async {});

    await NotificationService(plugin).rescheduleBreathingReminders(
      times: [DateTime(2020), DateTime(2099, 1, 2, 20, 30)],
      title: 't',
      body: 'b',
    );

    for (var id = 7000; id <= 7006; id++) {
      verify(() => plugin.cancel(id: id)).called(1);
    }
    final at =
        verify(
              () => plugin.zonedSchedule(
                id: 7001,
                title: 't',
                body: 'b',
                scheduledDate: captureAny(named: 'scheduledDate'),
                notificationDetails: any(named: 'notificationDetails'),
                androidScheduleMode: any(named: 'androidScheduleMode'),
              ),
            ).captured.single
            as tz.TZDateTime;
    expect((at.day, at.hour, at.minute), (2, 20, 30));
    verifyNoMoreInteractions(plugin);
  });

  test('açılan bildirim nefes olarak sayılır', () {
    expect(NotificationService.typeForId(7000), 'breathing');
    expect(NotificationService.typeForId(7006), 'breathing');
    expect(NotificationService.typeForId(7007), 'other');
  });
}
