import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/core/services/app_update_service.dart';
import 'package:nutrilens/core/services/notification_service.dart';
import 'package:nutrilens/core/services/retention_notifications.dart';

void main() {
  group('retention_notifications', () {
    test('nextWeeklySummaryTime schedules upcoming Sunday 19:30', () {
      // 2026-12-09 is Wednesday
      final wed = DateTime(2026, 12, 9, 10, 0);
      expect(nextWeeklySummaryTime(wed), DateTime(2026, 12, 13, 19, 30));

      // Sunday before 19:30 -> same Sunday 19:30
      final sunMorning = DateTime(2026, 12, 13, 12, 0);
      expect(nextWeeklySummaryTime(sunMorning), DateTime(2026, 12, 13, 19, 30));

      // Sunday after 19:30 -> next Sunday 19:30
      final sunNight = DateTime(2026, 12, 13, 20, 0);
      expect(nextWeeklySummaryTime(sunNight), DateTime(2026, 12, 20, 19, 30));
    });

    test('weeklySummaryWeekStart is the Monday of the summarised week', () {
      expect(
        weeklySummaryWeekStart(DateTime(2026, 12, 13, 19, 30)),
        DateTime(2026, 12, 7),
      );
    });

    test('dormantReengageTime schedules 7 days ahead at 18:00', () {
      final now = DateTime(2026, 12, 13, 9, 15);
      expect(dormantReengageTime(now), DateTime(2026, 12, 20, 18, 0));
    });

    test('NotificationService.typeForId maps retention ids', () {
      expect(NotificationService.typeForId(6000), 'weekly_summary');
      expect(NotificationService.typeForId(6001), 'reengage');
      expect(NotificationService.typeForId(6002), 'counterfeit');
    });
  });

  group('isVersionOlder', () {
    test('compares semver triplets cleanly', () {
      expect(isVersionOlder('1.2.3', '1.5.7'), isTrue);
      expect(isVersionOlder('1.5.6+26', '1.5.7'), isTrue);
      expect(isVersionOlder('1.5.7', '1.5.7'), isFalse);
      expect(isVersionOlder('1.5.7+27', '1.5.7'), isFalse);
      expect(isVersionOlder('1.10.0', '1.5.7'), isFalse);
      expect(isVersionOlder('invalid', '1.5.7'), isFalse);
    });
  });
}
