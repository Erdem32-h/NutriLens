import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nutrilens/core/providers/locale_provider.dart';
import 'package:nutrilens/core/services/calorie_target_calculator.dart';
import 'package:nutrilens/features/profile/domain/entities/user_metrics_entity.dart';
import 'package:nutrilens/features/profile/presentation/providers/user_metrics_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  UserMetricsEntity metrics({String userId = 'user-1'}) => UserMetricsEntity(
    userId: userId,
    sex: BiologicalSex.male,
    birthYear: 1990,
    heightCm: 180,
    weightKg: 80,
    activity: ActivityLevel.active,
    updatedAt: DateTime(2026, 8, 14),
  );

  group('dailyCalorieTargetProvider', () {
    test('metrics yoksa varsayilan 2000 doner', () async {
      final container = ProviderContainer(
        overrides: [userMetricsProvider.overrideWith((ref) async => null)],
      );
      addTearDown(container.dispose);

      await container.read(userMetricsProvider.future);

      expect(container.read(dailyCalorieTargetProvider), kDefaultDailyCalories);
    });

    test(
      'yukleniyor durumunda varsayilan 2000 doner (sifir veya null degil)',
      () async {
        final completer = Completer<UserMetricsEntity?>();
        final container = ProviderContainer(
          overrides: [
            userMetricsProvider.overrideWith((ref) => completer.future),
          ],
        );
        addTearDown(container.dispose);

        // userMetricsProvider henuz cozulmedi (AsyncLoading) — okuma bunu
        // tetikler ama .future'i beklemiyoruz.
        final target = container.read(dailyCalorieTargetProvider);

        expect(target, kDefaultDailyCalories);
        expect(target, isNot(0));

        // Temizlik: asili kalan future'i cozup testi kapat.
        completer.complete(null);
        await container.read(userMetricsProvider.future);
      },
    );

    test('hata durumunda istisna sizmadan varsayilan 2000 doner', () async {
      final container = ProviderContainer(
        // Riverpod 3 varsayilani hata basina 10'a kadar exponential-backoff
        // retry deniyor (bkz. ProviderContainer.defaultRetry) — bu da testi
        // 30 saniyelik zaman asimina sokar. Test amaci hatanin state'e
        // yansimasi, otomatik iyilesme degil; bu container icin kapatiyoruz.
        retry: (retryCount, error) => null,
        overrides: [
          userMetricsProvider.overrideWith((ref) async {
            throw Exception('boom');
          }),
        ],
      );
      addTearDown(container.dispose);

      // Future'in AsyncError'a cozulmesini bekle; hata burada yutuluyor —
      // asil iddia asagida dailyCalorieTargetProvider'in fircalanmamasi.
      await container.read(userMetricsProvider.future).catchError((_) => null);

      expect(() => container.read(dailyCalorieTargetProvider), returnsNormally);
      expect(container.read(dailyCalorieTargetProvider), kDefaultDailyCalories);
    });

    test('metrics varsa hesaplayicinin sonucuyla ayni deger doner', () async {
      final m = metrics();
      final container = ProviderContainer(
        overrides: [userMetricsProvider.overrideWith((ref) async => m)],
      );
      addTearDown(container.dispose);

      await container.read(userMetricsProvider.future);

      final expected = calculateCalorieTarget(
        m.toCalculatorInput(DateTime.now()),
      ).target;

      expect(container.read(dailyCalorieTargetProvider), expected);
      expect(expected, isNot(kDefaultDailyCalories));
    });
  });

  // personalDailyCaloriesProvider "metrics VAR mi" ayrimini tek yerde toplar.
  // dailyCalorieTargetProvider her zaman bir sayi (2000 dahil) dondugu icin bu
  // ayrimi ondan turetmek yanlis olur — asagidaki testler ozellikle "metrics
  // yok -> null" ile "metrics var -> hesaplanan sayi" arasindaki farki
  // koruyor. Ucuncu ekranin kendi kopyasini yazmasina gerek kalmasin diye
  // cikarilan sağlayici bu.
  group('personalDailyCaloriesProvider', () {
    test('metrics yoksa null doner', () async {
      final container = ProviderContainer(
        overrides: [userMetricsProvider.overrideWith((ref) async => null)],
      );
      addTearDown(container.dispose);

      await container.read(userMetricsProvider.future);

      expect(container.read(personalDailyCaloriesProvider), isNull);
    });

    test('yukleniyor durumunda null doner (henuz metrics cozulmedi)', () async {
      final completer = Completer<UserMetricsEntity?>();
      final container = ProviderContainer(
        overrides: [
          userMetricsProvider.overrideWith((ref) => completer.future),
        ],
      );
      addTearDown(container.dispose);

      expect(container.read(personalDailyCaloriesProvider), isNull);

      completer.complete(null);
      await container.read(userMetricsProvider.future);
    });

    test('hata durumunda istisna sizmadan null doner', () async {
      final container = ProviderContainer(
        // dailyCalorieTargetProvider testindeki ayni gerekce: varsayilan
        // retry testi 30 saniyelik zaman asimina sokuyor.
        retry: (retryCount, error) => null,
        overrides: [
          userMetricsProvider.overrideWith((ref) async {
            throw Exception('boom');
          }),
        ],
      );
      addTearDown(container.dispose);

      await container.read(userMetricsProvider.future).catchError((_) => null);

      expect(
        () => container.read(personalDailyCaloriesProvider),
        returnsNormally,
      );
      expect(container.read(personalDailyCaloriesProvider), isNull);
    });

    test('metrics varsa hesaplanan hedefi doner (null degil)', () async {
      final m = metrics();
      final container = ProviderContainer(
        overrides: [userMetricsProvider.overrideWith((ref) async => m)],
      );
      addTearDown(container.dispose);

      await container.read(userMetricsProvider.future);

      final expected = calculateCalorieTarget(
        m.toCalculatorInput(DateTime.now()),
      ).target;

      expect(container.read(personalDailyCaloriesProvider), expected);
      expect(container.read(personalDailyCaloriesProvider), isNotNull);
    });
  });

  group('health restricted users', () {
    Future<ProviderContainer> containerFor({
      required Map<String, Object> prefs,
      int birthYear = 1990,
    }) async {
      SharedPreferences.setMockInitialValues(prefs);
      final instance = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(instance),
          userMetricsProvider.overrideWith(
            (ref) async => UserMetricsEntity(
              userId: 'user-1',
              sex: BiologicalSex.male,
              birthYear: birthYear,
              heightCm: 180,
              weightKg: 90,
              targetWeightKg: 75,
              activity: ActivityLevel.light,
              updatedAt: DateTime(2026, 8, 14),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      await container.read(userMetricsProvider.future);
      return container;
    }

    int maintenance(ProviderContainer c) => calculateCalorieTarget(
      c.read(userMetricsProvider).value!.toCalculatorInput(DateTime.now()),
    ).tdee;

    test('a listed condition removes the deficit', () async {
      final c = await containerFor(
        prefs: {'health_safety_has_condition': true},
      );
      expect(c.read(dailyCalorieTargetProvider), maintenance(c));
    });

    test('an earlier adapted target cannot bring the deficit back', () async {
      final c = await containerFor(
        prefs: {
          'health_safety_has_condition': true,
          'adaptive_calorie_target_kcal': 2000,
        },
      );
      expect(c.read(dailyCalorieTargetProvider), maintenance(c));
    });

    test('a minor gets no deficit even after answering "none"', () async {
      final c = await containerFor(
        prefs: {'health_safety_has_condition': false},
        birthYear: DateTime.now().year - 17,
      );
      expect(c.read(dailyCalorieTargetProvider), maintenance(c));
    });

    test('answering "none" as an adult keeps the deficit', () async {
      final c = await containerFor(
        prefs: {'health_safety_has_condition': false},
      );
      expect(c.read(dailyCalorieTargetProvider), lessThan(maintenance(c)));
    });
  });
}
