import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/core/services/calorie_target_calculator.dart';
import 'package:nutrilens/core/services/health_safety_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('isHealthRestricted', () {
    test('a listed condition restricts', () {
      expect(isHealthRestricted(hasCondition: true, age: 30), isTrue);
      expect(isHealthRestricted(hasCondition: true, age: null), isTrue);
    });

    test('a minor is restricted whatever they answered', () {
      expect(isHealthRestricted(hasCondition: false, age: 17), isTrue);
      expect(isHealthRestricted(hasCondition: null, age: 17), isTrue);
    });

    test('an adult without a condition is not restricted', () {
      expect(isHealthRestricted(hasCondition: false, age: 18), isFalse);
      expect(isHealthRestricted(hasCondition: null, age: 40), isFalse);
      expect(isHealthRestricted(hasCondition: null, age: null), isFalse);
    });
  });

  test('the store tells "not asked" apart from "none"', () async {
    SharedPreferences.setMockInitialValues({});
    final store = HealthSafetyStore(await SharedPreferences.getInstance());
    expect(store.hasCondition, isNull);

    await store.setHasCondition(false);
    expect(store.hasCondition, isFalse);

    await store.clear();
    expect(store.hasCondition, isNull);
  });

  group('calculateCalorieTarget without a deficit', () {
    CalorieTargetResult target(double goalKg, {required bool allowed}) =>
        calculateCalorieTarget(
          CalorieTargetInput(
            sex: BiologicalSex.female,
            age: 30,
            heightCm: 165,
            weightKg: 80,
            targetWeightKg: goalKg,
            activity: ActivityLevel.light,
            deficitAllowed: allowed,
          ),
        );

    test('a lower goal weight keeps maintenance calories', () {
      final open = target(65, allowed: true);
      final restricted = target(65, allowed: false);
      expect(open.target, lessThan(open.tdee));
      expect(restricted.target, restricted.tdee);
    });

    test('a gain goal is not touched', () {
      expect(
        target(90, allowed: false).target,
        target(90, allowed: true).target,
      );
    });
  });
}
