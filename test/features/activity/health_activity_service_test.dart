import 'package:flutter_test/flutter_test.dart';
import 'package:health/health.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nutrilens/features/activity/data/health_activity_service.dart';

class _MockHealth extends Mock implements Health {}

void main() {
  final now = DateTime(2026, 12, 15, 18);
  late _MockHealth health;

  setUp(() {
    health = _MockHealth();
    when(() => health.configure()).thenAnswer((_) async {});
    when(
      () => health.getTotalStepsInInterval(any(), any()),
    ).thenAnswer((_) async => 4200);
    when(
      () => health.getHealthDataFromTypes(
        types: any(named: 'types'),
        startTime: any(named: 'startTime'),
        endTime: any(named: 'endTime'),
      ),
    ).thenAnswer((_) async => []);
    when(() => health.removeDuplicates(any())).thenReturn([]);
  });

  setUpAll(() => registerFallbackValue(DateTime(2026)));

  void permission(bool? Function(HealthDataType type) answer) {
    when(
      () =>
          health.hasPermissions(any(), permissions: any(named: 'permissions')),
    ).thenAnswer((call) async {
      final types = call.positionalArguments.first as List<HealthDataType>;
      final answers = types.map(answer);
      if (answers.contains(false)) return false;
      return answers.contains(null) ? null : true;
    });
  }

  test(
    'iOS: HealthKit okuma iznini açıklamasa da (null) veri okunur',
    () async {
      permission((_) => null);
      final today = await DeviceHealthActivityService(
        health: health,
      ).readTodayActivity(now);
      expect(today?.steps, 4200);
    },
  );

  test('Android: yalnız adım izni verilirse adım görünür', () async {
    permission((type) => type == HealthDataType.STEPS);
    final today = await DeviceHealthActivityService(
      health: health,
    ).readTodayActivity(now);
    expect(today?.steps, 4200);
    expect(today?.activeCaloriesKcal, isNull);
  });

  test('Android: hiçbir izin yoksa veri yok', () async {
    permission((_) => false);
    final today = await DeviceHealthActivityService(
      health: health,
    ).readTodayActivity(now);
    expect(today, isNull);
  });
}
