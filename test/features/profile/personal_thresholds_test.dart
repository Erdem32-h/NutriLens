import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/core/providers/locale_provider.dart';
import 'package:nutrilens/core/services/personal_fit_calculator.dart';
import 'package:nutrilens/features/product/domain/entities/nutriments_entity.dart';
import 'package:nutrilens/features/profile/domain/personal_thresholds.dart';
import 'package:nutrilens/features/profile/presentation/providers/personal_priorities_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('PersonalThresholds JSON round-trip preserves fields', () {
    const t = PersonalThresholds(
      maxSugarPer100g: 10.0,
      maxSaltPer100g: 0.8,
      minProteinPer100g: 15.0,
    );
    final decoded = PersonalThresholds.fromJson(t.toJson());
    expect(decoded, t);
    expect(decoded.isEmpty, isFalse);
    expect(const PersonalThresholds().isEmpty, isTrue);
  });

  test('PersonalFitCalculator applies custom thresholds and beverage halving', () {
    // 12 g sugar passes default threshold as amber (<= 22.5), but fails a strict 10 g ceiling as red.
    final strictFit = PersonalFitCalculator.evaluate(
      per100g: const NutrimentsEntity(sugars: 12.0),
      priorities: const {FitCriterion.lowSugar},
      thresholds: const PersonalThresholds(maxSugarPer100g: 10.0),
    );
    expect(strictFit.reasons.single.signal, FitSignal.red);

    // For beverages, 10 g ceiling is halved to 5 g -> 6 g sugar is red.
    final beverageFit = PersonalFitCalculator.evaluate(
      per100g: const NutrimentsEntity(sugars: 6.0),
      priorities: const {FitCriterion.lowSugar},
      isBeverage: true,
      thresholds: const PersonalThresholds(maxSugarPer100g: 10.0),
    );
    expect(beverageFit.reasons.single.signal, FitSignal.red);

    // Custom high-protein target: 12 g protein is amber under minProtein 15 g (half=7.5).
    final proteinFit = PersonalFitCalculator.evaluate(
      per100g: const NutrimentsEntity(proteins: 12.0),
      priorities: const {FitCriterion.highProtein},
      thresholds: const PersonalThresholds(minProteinPer100g: 15.0),
    );
    expect(proteinFit.reasons.single.signal, FitSignal.amber);
  });

  test(
    'PersonalThresholdsNotifier persists updates and resets cleanly',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      expect(
        container.read(personalThresholdsProvider),
        const PersonalThresholds(),
      );

      await container
          .read(personalThresholdsProvider.notifier)
          .update(const PersonalThresholds(maxSugarPer100g: 8.0));
      expect(container.read(personalThresholdsProvider).maxSugarPer100g, 8.0);
      expect(prefs.getString('personal_thresholds'), isNotNull);

      await container.read(personalThresholdsProvider.notifier).reset();
      expect(container.read(personalThresholdsProvider).isEmpty, isTrue);
      expect(prefs.getString('personal_thresholds'), isNull);
    },
  );
}
