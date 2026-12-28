import 'package:flutter_test/flutter_test.dart';
import 'package:health/health.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nutrilens/features/activity/data/health_data_service.dart';
import 'package:nutrilens/features/activity/domain/health_data.dart';

class _MockHealth extends Mock implements Health {}

DateTime dec(int day, [int hour = 0, int minute = 0]) =>
    DateTime(2026, 12, day, hour, minute);

HealthDataPoint point(
  HealthDataType type,
  DateTime from,
  DateTime to,
  HealthValue value, {
  String app = '',
}) => HealthDataPoint(
  uuid: '$type$from',
  value: value,
  type: type,
  unit: HealthDataUnit.NO_UNIT,
  dateFrom: from,
  dateTo: to,
  sourcePlatform: HealthPlatformType.googleHealthConnect,
  sourceDeviceId: '',
  sourceId: '',
  sourceName: app,
);

HealthDataPoint number(
  HealthDataType type,
  DateTime from,
  DateTime to,
  num value, {
  String app = '',
}) => point(type, from, to, NumericHealthValue(numericValue: value), app: app);

void main() {
  late _MockHealth health;

  /// What the raw query returns, whichever types are asked for.
  late List<HealthDataPoint> raw;
  late List<HealthDataPoint> buckets;

  setUpAll(() => registerFallbackValue(DateTime(2026)));

  setUp(() {
    health = _MockHealth();
    raw = [];
    buckets = [];
    when(() => health.configure()).thenAnswer((_) async {});
    when(
      () => health.getHealthDataFromTypes(
        types: any(named: 'types'),
        startTime: any(named: 'startTime'),
        endTime: any(named: 'endTime'),
      ),
    ).thenAnswer((call) async {
      final types = call.namedArguments[#types] as List<HealthDataType>;
      return raw.where((p) => types.contains(p.type)).toList();
    });
    when(
      () => health.getHealthIntervalDataFromTypes(
        types: any(named: 'types'),
        startDate: any(named: 'startDate'),
        endDate: any(named: 'endDate'),
        interval: any(named: 'interval'),
      ),
    ).thenAnswer((call) async {
      final types = call.namedArguments[#types] as List<HealthDataType>;
      return buckets.where((p) => types.contains(p.type)).toList();
    });
  });

  void permission(bool? Function(HealthDataType type) answer) {
    when(
      () =>
          health.hasPermissions(any(), permissions: any(named: 'permissions')),
    ).thenAnswer((call) async {
      final types = call.positionalArguments.first as List<HealthDataType>;
      final answers = types.map(answer).toList();
      if (answers.contains(false)) return false;
      return answers.contains(null) ? null : true;
    });
  }

  void request(bool answer) {
    when(
      () => health.requestAuthorization(
        any(),
        permissions: any(named: 'permissions'),
      ),
    ).thenAnswer((_) async => answer);
  }

  HealthDataService android() =>
      DeviceHealthDataService(health: health, isAndroid: true);
  HealthDataService iphone() =>
      DeviceHealthDataService(health: health, isAndroid: false);

  void verifyNoRawRead() => verifyNever(
    () => health.getHealthDataFromTypes(
      types: any(named: 'types'),
      startTime: any(named: 'startTime'),
      endTime: any(named: 'endTime'),
    ),
  );

  List<HealthDataType> queriedTypes() => [
    for (final types in verify(
      () => health.getHealthDataFromTypes(
        types: captureAny(named: 'types'),
        startTime: any(named: 'startTime'),
        endTime: any(named: 'endTime'),
      ),
    ).captured)
      ...types as List<HealthDataType>,
  ];

  group('reading', () {
    test(
      'iPhone does not say whether reading is allowed: it is tried',
      () async {
        permission((_) => null);
        buckets = [number(HealthDataType.STEPS, dec(27), dec(28), 4200)];
        expect(await iphone().readDaily(HealthMetric.steps, dec(27), dec(28)), {
          dec(27): 4200,
        });
      },
    );

    test('Android: one permission given shows that one only', () async {
      permission((type) => type == HealthDataType.STEPS);
      buckets = [number(HealthDataType.STEPS, dec(27), dec(28), 4200)];
      raw = [number(HealthDataType.SLEEP_SESSION, dec(27), dec(27, 7), 420)];
      final service = android();
      expect(await service.readDaily(HealthMetric.steps, dec(27), dec(28)), {
        dec(27): 4200,
      });
      expect(
        await service.readDaily(HealthMetric.sleep, dec(27), dec(28)),
        isEmpty,
      );
    });

    test(
      'calories come summed by the phone, so two devices count once',
      () async {
        permission((_) => true);
        buckets = [
          number(HealthDataType.ACTIVE_ENERGY_BURNED, dec(27), dec(28), 310),
        ];
        expect(
          await android().readDaily(HealthMetric.activeKcal, dec(27), dec(28)),
          {dec(27): 310},
        );
        verifyNoRawRead();
      },
    );

    test('a bucket past the asked days is left out', () async {
      permission((_) => null);
      buckets = [
        number(HealthDataType.STEPS, dec(27), dec(28), 4200),
        number(HealthDataType.STEPS, dec(28), dec(29), 50),
      ];
      expect(await iphone().readDaily(HealthMetric.steps, dec(27), dec(28)), {
        dec(27): 4200,
      });
    });

    test('sleep is read from 18:00 the evening before', () async {
      permission((_) => true);
      raw = [
        number(HealthDataType.SLEEP_DEEP, dec(26, 22), dec(27, 2), 240),
        number(HealthDataType.SLEEP_REM, dec(27, 2), dec(27, 5), 180),
        number(HealthDataType.SLEEP_SESSION, dec(26, 22), dec(27, 5), 420),
        // Woke up the day before the asked range.
        number(HealthDataType.SLEEP_LIGHT, dec(26, 17), dec(26, 17, 59), 59),
      ];
      expect(await android().readDaily(HealthMetric.sleep, dec(27), dec(28)), {
        dec(27): 420,
      });
      final starts = verify(
        () => health.getHealthDataFromTypes(
          types: any(named: 'types'),
          startTime: captureAny(named: 'startTime'),
          endTime: any(named: 'endTime'),
        ),
      ).captured;
      expect(starts.toSet(), {dec(26, 18)});
    });

    test('pulse keeps the last value, HRV the average of the day', () async {
      permission((_) => true);
      raw = [
        number(HealthDataType.RESTING_HEART_RATE, dec(27, 6), dec(27, 6), 60),
        number(HealthDataType.RESTING_HEART_RATE, dec(27, 9), dec(27, 9), 58),
        number(
          HealthDataType.HEART_RATE_VARIABILITY_RMSSD,
          dec(27, 2),
          dec(27, 2),
          40,
        ),
        number(
          HealthDataType.HEART_RATE_VARIABILITY_RMSSD,
          dec(27, 3),
          dec(27, 3),
          50,
        ),
      ];
      final service = android();
      expect(
        await service.readDaily(
          HealthMetric.restingHeartRate,
          dec(27),
          dec(28),
        ),
        {dec(27): 58},
      );
      expect(await service.readDaily(HealthMetric.hrv, dec(27), dec(28)), {
        dec(27): 45,
      });
    });

    test('each phone is asked for the HRV it has', () async {
      permission((_) => null);
      await android().readDaily(HealthMetric.hrv, dec(27), dec(28));
      expect(queriedTypes(), [HealthDataType.HEART_RATE_VARIABILITY_RMSSD]);
      await iphone().readDaily(HealthMetric.hrv, dec(27), dec(28));
      expect(queriedTypes(), [HealthDataType.HEART_RATE_VARIABILITY_SDNN]);
    });

    test('no Health Connect on the phone gives nothing, not a crash', () async {
      when(
        () => health.hasPermissions(
          any(),
          permissions: any(named: 'permissions'),
        ),
      ).thenThrow(UnsupportedError('no Health Connect'));
      final service = android();
      expect(
        await service.readDaily(HealthMetric.steps, dec(27), dec(28)),
        isEmpty,
      );
      expect(await service.readWorkouts(dec(27), dec(28)), isEmpty);
      expect(await service.requestAccess(), isFalse);
      expect(await service.hasMissingAccess(), isFalse);
    });
  });

  group('workouts', () {
    HealthDataPoint run({int? distance, int? kcal, String app = ''}) => point(
      HealthDataType.WORKOUT,
      dec(27, 18),
      dec(27, 18, 32),
      WorkoutHealthValue(
        workoutActivityType: HealthWorkoutActivityType.RUNNING_TREADMILL,
        totalDistance: distance,
        totalEnergyBurned: kcal,
      ),
      app: app,
    );

    test('two apps writing the same run on Android count once', () async {
      permission((_) => true);
      raw = [
        // The plugin adds up what every app wrote during the workout.
        for (final app in ['watch', 'phone']) ...[
          run(distance: 10480, kcal: 580, app: app),
          for (final (type, value) in [
            (HealthDataType.DISTANCE_DELTA, 2620),
            (HealthDataType.TOTAL_CALORIES_BURNED, 145.2),
          ]) ...[
            number(type, dec(27, 18), dec(27, 18, 16), value, app: app),
            number(type, dec(27, 18, 16), dec(27, 18, 32), value, app: app),
          ],
        ],
      ];
      final read = (await android().readWorkouts(dec(27), dec(28))).single;
      expect(read.distanceMeters, 5240);
      expect(read.kcal, 290);
    });

    // Health Connect's own total leaves out apps the person hasn't ranked,
    // and fills in resting calories instead.
    test("what another app wrote is not the workout's", () async {
      permission((_) => true);
      raw = [
        run(distance: 5240, kcal: 35, app: 'watch'),
        number(
          HealthDataType.DISTANCE_DELTA,
          dec(27, 18),
          dec(27, 18, 32),
          5240,
          app: 'phone',
        ),
      ];
      buckets = [
        number(
          HealthDataType.TOTAL_CALORIES_BURNED,
          dec(27, 18),
          dec(27, 18, 32),
          35,
        ),
      ];
      final read = (await android().readWorkouts(dec(27), dec(28))).single;
      expect(read.distanceMeters, isNull);
      expect(read.kcal, isNull);
    });

    test('carry their kind, distance and calories', () async {
      permission((_) => null);
      raw = [run(distance: 5240, kcal: 290)];
      final read = (await iphone().readWorkouts(dec(27), dec(28))).single;
      expect(read.kind, WorkoutKind.running);
      expect(read.distanceMeters, 5240);
      expect(read.kcal, 290);
      expect(read.duration, const Duration(minutes: 32));
    });

    test('0 distance or calories means not recorded', () async {
      permission((_) => null);
      raw = [run(distance: 0, kcal: 0)];
      final read = (await iphone().readWorkouts(dec(27), dec(28))).single;
      expect(read.distanceMeters, isNull);
      expect(read.kcal, isNull);
    });

    test('Android needs distance, calories and steps for them too', () async {
      for (final missing in [
        HealthDataType.DISTANCE_DELTA,
        HealthDataType.TOTAL_CALORIES_BURNED,
        HealthDataType.STEPS,
      ]) {
        permission((type) => type != missing);
        raw = [run()];
        expect(await android().readWorkouts(dec(27), dec(28)), isEmpty);
      }
      verifyNoRawRead();
    });
  });

  group('access', () {
    List<HealthDataType> requested() =>
        verify(
              () => health.requestAuthorization(
                captureAny(),
                permissions: any(named: 'permissions'),
              ),
            ).captured.single
            as List<HealthDataType>;

    test('asks for exactly what is shown, and never for weight', () async {
      permission((_) => false);
      request(true);
      expect(await android().requestAccess(), isTrue);
      expect(requested(), [
        HealthDataType.STEPS,
        HealthDataType.ACTIVE_ENERGY_BURNED,
        HealthDataType.SLEEP_SESSION,
        HealthDataType.RESTING_HEART_RATE,
        HealthDataType.WORKOUT,
        HealthDataType.DISTANCE_DELTA,
        HealthDataType.TOTAL_CALORIES_BURNED,
        HealthDataType.HEART_RATE_VARIABILITY_RMSSD,
      ]);
      expect(await iphone().requestAccess(), isTrue);
      expect(requested(), [
        HealthDataType.STEPS,
        HealthDataType.ACTIVE_ENERGY_BURNED,
        HealthDataType.SLEEP_ASLEEP,
        HealthDataType.RESTING_HEART_RATE,
        HealthDataType.WORKOUT,
        HealthDataType.HEART_RATE_VARIABILITY_SDNN,
      ]);
    });

    test('refusing the new ones keeps an older permission working', () async {
      permission((type) => type == HealthDataType.STEPS);
      request(false);
      expect(await android().requestAccess(), isTrue);
    });

    test('refusing everything is a refusal', () async {
      permission((_) => false);
      request(false);
      expect(await android().requestAccess(), isFalse);
    });

    test('missing access is known on Android only', () async {
      permission((type) => type != HealthDataType.WORKOUT);
      expect(await android().hasMissingAccess(), isTrue);
      permission((_) => null);
      expect(await iphone().hasMissingAccess(), isFalse);
      permission((_) => true);
      expect(await android().hasMissingAccess(), isFalse);
    });
  });
}
