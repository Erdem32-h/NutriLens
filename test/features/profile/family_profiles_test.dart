import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/core/services/personal_fit_calculator.dart';
import 'package:nutrilens/features/product/domain/entities/nutriments_entity.dart';
import 'package:nutrilens/features/profile/domain/family_member_profile.dart';

void main() {
  group('FamilyFitEvaluation.evaluate', () {
    test(
      'counts compatible members and flags allergen conflict for a member',
      () {
        const primaryFit = PersonalFit(
          level: FitLevel.good,
          score: 100,
          reasons: [],
        );
        const spouse = FamilyMemberProfile(
          id: '1',
          name: 'Eşim',
          allergens: ['gluten'],
        );
        const mom = FamilyMemberProfile(
          id: '2',
          name: 'Anne',
          allergens: ['peanuts'],
        );

        final eval = FamilyFitEvaluation.evaluate(
          primaryName: 'Ben',
          primaryFit: primaryFit,
          members: const [spouse, mom],
          per100g: const NutrimentsEntity(sugars: 4),
          ingredientsText: 'buğday unu, su, tuz',
        );

        expect(eval.totalCount, 3);
        expect(eval.compatibleCount, 2);
        expect(eval.allCompatible, isFalse);
        expect(eval.conflicts.single.memberName, 'Eşim');
      },
    );

    test('round-trips FamilyMemberProfile JSON cleanly', () {
      const m = FamilyMemberProfile(
        id: 'm1',
        name: 'Eşim',
        allergens: ['lactose'],
        priorities: {FitCriterion.lowSugar, FitCriterion.highFiber},
      );
      final restored = FamilyMemberProfile.fromJson(m.toJson());
      expect(restored.id, 'm1');
      expect(restored.name, 'Eşim');
      expect(restored.allergens, ['lactose']);
      expect(restored.priorities, {
        FitCriterion.lowSugar,
        FitCriterion.highFiber,
      });
    });
  });
}
