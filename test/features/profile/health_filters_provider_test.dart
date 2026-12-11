import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/core/providers/locale_provider.dart';
import 'package:nutrilens/features/profile/presentation/providers/health_filters_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('kayıtlı filtreler ilk okumada hazır (boş ilk kare yok)', () async {
    SharedPreferences.setMockInitialValues({
      'health_filters_allergens': ['lactose'],
      'health_filters_diets': ['vegan'],
    });
    final prefs = await SharedPreferences.getInstance();
    final c = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(c.dispose);

    final state = c.read(healthFiltersProvider);

    expect(state.allergens, ['lactose']);
    expect(state.diets, ['vegan']);
  });

  test('toggle kaydı yazar', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final c = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(c.dispose);

    c.read(healthFiltersProvider.notifier).toggleAllergen('peanut');

    expect(prefs.getStringList('health_filters_allergens'), ['peanut']);
  });
}
