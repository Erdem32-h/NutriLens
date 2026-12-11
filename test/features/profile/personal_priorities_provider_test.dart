import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/core/providers/locale_provider.dart';
import 'package:nutrilens/core/services/personal_fit_calculator.dart';
import 'package:nutrilens/features/profile/presentation/providers/personal_priorities_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

ProviderContainer _containerOver(SharedPreferences prefs) {
  final container = ProviderContainer(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<SharedPreferences> prefsWith(Map<String, Object> values) async {
    SharedPreferences.setMockInitialValues(values);
    return SharedPreferences.getInstance();
  }

  group('personalPrioritiesProvider', () {
    test('ilk kurulumda öncelik yok', () async {
      final c = _containerOver(await prefsWith({}));
      expect(c.read(personalPrioritiesProvider), isEmpty);
    });

    test('toggle ekler, ikinci toggle çıkarır', () async {
      final c = _containerOver(await prefsWith({}));
      final notifier = c.read(personalPrioritiesProvider.notifier);

      notifier.toggle(FitCriterion.lowSugar);
      expect(c.read(personalPrioritiesProvider), {FitCriterion.lowSugar});

      notifier.toggle(FitCriterion.lowSugar);
      expect(c.read(personalPrioritiesProvider), isEmpty);
    });

    test(
      'her değişiklik yeni bir küme üretir (yerinde mutasyon yok)',
      () async {
        final c = _containerOver(await prefsWith({}));
        final before = c.read(personalPrioritiesProvider);

        c
            .read(personalPrioritiesProvider.notifier)
            .toggle(FitCriterion.lowSalt);

        expect(before, isEmpty);
        expect(identical(before, c.read(personalPrioritiesProvider)), isFalse);
      },
    );

    test('yeniden başlatmada seçimler korunur', () async {
      final prefs = await prefsWith({});
      _containerOver(prefs).read(personalPrioritiesProvider.notifier)
        ..toggle(FitCriterion.highFiber)
        ..toggle(FitCriterion.avoidAdditives);

      final restarted = _containerOver(prefs);
      expect(restarted.read(personalPrioritiesProvider), {
        FitCriterion.highFiber,
        FitCriterion.avoidAdditives,
      });
    });

    test('kayıttaki bilinmeyen ad yok sayılır', () async {
      final c = _containerOver(
        await prefsWith({
          'personal_priorities': ['lowSugar', 'removedInFuture'],
        }),
      );
      expect(c.read(personalPrioritiesProvider), {FitCriterion.lowSugar});
    });
  });
}
