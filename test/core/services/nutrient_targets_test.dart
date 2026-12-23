import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/core/services/nutrient_targets.dart';

void main() {
  group('proteinTargetGrams', () {
    test('follows body weight: 0.83 g per kg', () {
      expect(proteinTargetGrams(weightKg: 80, restricted: false), 66);
      expect(proteinTargetGrams(weightKg: 55, restricted: false), 46);
    });

    test('uses the food label reference when the weight is unknown', () {
      expect(proteinTargetGrams(weightKg: null, restricted: false), 50);
    });

    test('gives no number to someone who should ask a doctor first', () {
      expect(proteinTargetGrams(weightKg: 80, restricted: true), isNull);
      expect(proteinTargetGrams(weightKg: null, restricted: true), isNull);
    });
  });

  group('NutrientIntake', () {
    test('adds up what is known and counts what is not', () {
      final intake = NutrientIntake.sum([12.5, null, 3, 0]);
      expect(intake.grams, 15.5);
      expect(intake.unknownCount, 1);
    });

    test('is empty without meals', () {
      final intake = NutrientIntake.sum(const []);
      expect(intake.grams, 0);
      expect(intake.unknownCount, 0);
    });
  });
}
