import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/features/breathing/domain/breathing_method.dart';
import 'package:nutrilens/features/breathing/domain/breathing_reminder_schedule.dart';

void main() {
  group('yöntem süreleri', () {
    // pattern, rounds, whole set in seconds — from the approved design.
    const expected = {
      (BreathingMethod.even, false): ('5-5', 12, 120),
      (BreathingMethod.longExhale, false): ('5-10', 8, 120),
      (BreathingMethod.longExhale, true): ('4-8', 10, 120),
      (BreathingMethod.box, false): ('5-5-5-5', 6, 120),
      (BreathingMethod.box, true): ('4-4-4-4', 8, 128),
      (BreathingMethod.fourSevenEight, false): ('4-7-8', 4, 76),
      (BreathingMethod.oneOneTwo, false): ('4-4-8', 8, 128),
    };
    for (final MapEntry(key: (method, easy), value: want) in expected.entries) {
      test('${method.name}${easy ? ' kolay' : ''}', () {
        final rhythm = method.rhythm(easy: easy);
        expect((rhythm.pattern, rhythm.rounds, rhythm.total.inSeconds), want);
      });
    }

    test('kolayı olmayan yöntem kolay seçiliyken de aynı kalır', () {
      const method = BreathingMethod.fourSevenEight;
      expect(method.rhythm(easy: true), same(method.standard));
    });
  });

  group('an', () {
    final rhythm = BreathingMethod.fourSevenEight.standard;
    BreathMoment at(int ms) => rhythm.at(Duration(milliseconds: ms))!;

    test('evre sınırları ve geri sayım', () {
      expect(at(0).phase, BreathPhase.inhale);
      expect(at(0).secondsLeft, 4);
      expect(at(3999).phase, BreathPhase.inhale);
      expect(at(3999).secondsLeft, 1);
      expect(at(4000).phase, BreathPhase.holdFull);
      expect(at(4000).secondsLeft, 7);
      expect(at(11000).phase, BreathPhase.exhale);
      expect(at(15000).progress, 0.5);
    });

    test('tur ilerler, set tam sürede biter', () {
      expect(at(18999).round, 1);
      expect(at(19000).round, 2);
      expect(at(19000).phase, BreathPhase.inhale);
      expect(at(75999).round, 4);
      expect(rhythm.at(const Duration(seconds: 76)), isNull);
    });

    test('kutuda iki tutma ayrı evre', () {
      final box = BreathingMethod.box.standard;
      expect(box.at(const Duration(seconds: 5))!.phase, BreathPhase.holdFull);
      expect(box.at(const Duration(seconds: 15))!.phase, BreathPhase.holdEmpty);
    });
  });

  group('hatırlatma saatleri', () {
    final now = DateTime(2027, 1, 1, 12);
    List<DateTime> times({int minute = 20 * 60 + 30, bool goalMet = false}) =>
        breathingReminderTimes(now: now, minuteOfDay: minute, goalMet: goalMet);

    test('bugünden başlayarak bir hafta', () {
      expect(times(), hasLength(7));
      expect(times().first, DateTime(2027, 1, 1, 20, 30));
      expect(times().last, DateTime(2027, 1, 7, 20, 30));
    });

    test('hedef dolunca bugünkü düşer', () {
      expect(times(goalMet: true).first, DateTime(2027, 1, 2, 20, 30));
    });

    test('geçmiş saat bugün kurulmaz', () {
      expect(times(minute: 8 * 60).first, DateTime(2027, 1, 2, 8));
    });
  });
}
