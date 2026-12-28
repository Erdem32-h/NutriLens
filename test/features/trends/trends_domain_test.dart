import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/features/water/domain/water_average.dart';
import 'package:nutrilens/features/water/domain/water_day.dart';
import 'package:nutrilens/features/weight/domain/weight_entry.dart';
import 'package:nutrilens/features/weight/domain/weight_progress.dart';

void main() {
  group('averageGlasses', () {
    WaterDay day(int glasses) =>
        WaterDay(day: '2026-12-21', glasses: glasses, goalGlasses: 8);

    test('geri alınmış (0 bardak) gün ortalamayı düşürmez', () {
      expect(averageGlasses([day(4), day(8), day(0)]), 6);
    });

    test('kayıt yoksa null', () {
      expect(averageGlasses([day(0)]), isNull);
      expect(averageGlasses([]), isNull);
    });
  });

  group('weightChangeBetween', () {
    const entries = [
      WeightEntry(day: '2026-12-21', weightKg: 79),
      WeightEntry(day: '2026-12-27', weightKg: 78.4),
      WeightEntry(day: '2026-12-28', weightKg: 70),
    ];

    test('dönemdeki ilk ve son kaydın farkı, bitiş günü hariç', () {
      expect(
        weightChangeBetween(
          entries,
          DateTime(2026, 12, 21),
          DateTime(2026, 12, 28),
        ),
        closeTo(-0.6, 0.001),
      );
    });

    test('haftada bir tartılanın değişimi önceki tartıya göre', () {
      expect(
        weightChangeBetween(entries, DateTime(2026, 12, 28), DateTime(2027)),
        closeTo(-8.4, 0.001),
      );
    });

    test('ilk tartının değişimi yok', () {
      expect(
        weightChangeBetween(
          entries,
          DateTime(2026, 12, 21),
          DateTime(2026, 12, 22),
        ),
        isNull,
      );
    });

    test('dönemde kayıt yoksa eski tartılar sayılmaz', () {
      expect(
        weightChangeBetween(entries, DateTime(2027), DateTime(2027, 2)),
        isNull,
      );
    });

    test('bitiş günü aralığa girmez, başlangıç günü girer', () {
      final inRange = weightEntriesBetween(
        entries,
        DateTime(2026, 12, 21),
        DateTime(2026, 12, 28),
      );
      expect([for (final e in inRange) e.day], ['2026-12-21', '2026-12-27']);
    });
  });
}
