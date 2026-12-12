import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/features/weight/domain/weight_entry.dart';
import 'package:nutrilens/features/weight/domain/weight_progress.dart';

WeightEntry e(String day, double kg, [double? target]) =>
    WeightEntry(day: day, weightKg: kg, targetWeightKg: target);

void main() {
  group('weightProgress', () {
    test('verme hedefi: 85 -> 75, simdi 82.4', () {
      final p = weightProgress([
        e('2026-11-01', 85, 75),
        e('2026-12-01', 82.4, 75),
      ], 75)!;
      expect(p.startKg, 85);
      expect(p.doneKg, closeTo(2.6, 1e-9));
      expect(p.totalKg, 10);
      expect(p.fraction, closeTo(0.26, 1e-9));
      expect(p.reached, isFalse);
    });

    test('alma hedefi ve hedefi gecme', () {
      final p = weightProgress([
        e('2026-11-01', 55, 60),
        e('2026-12-01', 60.5, 60),
      ], 60)!;
      expect(p.reached, isTrue);
      expect(p.fraction, 1);
      expect(p.doneKg, 5);
    });

    test('ters yonde gidis eksi ilerleme gostermez', () {
      final p = weightProgress([
        e('2026-11-01', 85, 75),
        e('2026-12-01', 87, 75),
      ], 75)!;
      expect(p.fraction, 0);
      expect(p.doneKg, 0);
    });

    test('hedef degisince baslangic yeni hedefin ilk kaydidir', () {
      final p = weightProgress([
        e('2026-09-01', 85, 75),
        e('2026-11-01', 75, 80),
        e('2026-12-01', 77, 80),
      ], 80)!;
      expect(p.startKg, 75);
      expect(p.doneKg, 2);
      expect(p.totalKg, 5);
    });

    test('ayni hedefe geri donulse de yalniz kesintisiz son dizi sayilir', () {
      final p = weightProgress([
        e('2026-09-01', 90, 75),
        e('2026-10-01', 85),
        e('2026-11-01', 84, 75),
      ], 75)!;
      expect(p.startKg, 84);
    });

    test('hedef, kayit yok ya da baslangic zaten hedefse null', () {
      expect(weightProgress([e('2026-12-01', 80)], null), isNull);
      expect(weightProgress(const [], 75), isNull);
      expect(weightProgress([e('2026-12-01', 75, 75)], 75), isNull);
    });
  });

  group('weightChange', () {
    final now = DateTime(2026, 12, 13, 10);
    test('penceredeki ilk ve son kaydin farki', () {
      expect(
        weightChange([
          e('2026-10-01', 90),
          e('2026-11-20', 83.5),
          e('2026-12-13', 82.4),
        ], now),
        closeTo(-1.1, 1e-9),
      );
    });
    test('pencerede iki kayit yoksa null', () {
      expect(weightChange([e('2026-12-13', 82)], now), isNull);
      expect(
        weightChange([e('2026-10-01', 90), e('2026-12-13', 82)], now),
        isNull,
      );
    });
  });

  test('parseWeightKg virgul, nokta ve Arap rakamlarini kabul eder', () {
    expect(parseWeightKg('82,4'), 82.4);
    expect(parseWeightKg(' 82.4 '), 82.4);
    expect(parseWeightKg('٨٢٫٤'), 82.4);
    expect(parseWeightKg('30'), 30);
    expect(parseWeightKg('300'), 300);
    expect(parseWeightKg('29.9'), isNull);
    expect(parseWeightKg('300.1'), isNull);
    expect(parseWeightKg('8,2,4'), isNull);
    expect(parseWeightKg(''), isNull);
    expect(parseWeightKg('NaN'), isNull);
  });

  group('weightReminderTimes', () {
    test('son kayittan 7/14/21/28 gun sonra 09:00', () {
      expect(
        weightReminderTimes(
          now: DateTime(2026, 12, 13, 10),
          lastDay: '2026-12-13',
        ),
        [
          DateTime(2026, 12, 20, 9),
          DateTime(2026, 12, 27, 9),
          DateTime(2027, 1, 3, 9),
          DateTime(2027, 1, 10, 9),
        ],
      );
    });
    test('kayit girmeden her gun acmak haftaliktan sik hatirlatma uretmez', () {
      final slots = <DateTime>{};
      for (var d = 14; d <= 31; d++) {
        slots.add(
          weightReminderTimes(
            now: DateTime(2026, 12, d, 12),
            lastDay: '2026-12-13',
          ).first,
        );
      }
      expect(slots, {
        DateTime(2026, 12, 20, 9),
        DateTime(2026, 12, 27, 9),
        DateTime(2027, 1, 3, 9),
      });
    });
    test('28 gunden sonra susar', () {
      expect(
        weightReminderTimes(now: DateTime(2027, 2, 1), lastDay: '2026-12-13'),
        isEmpty,
      );
    });
  });
}
