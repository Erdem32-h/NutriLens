import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/locale_provider.dart'
    show sharedPreferencesProvider;
import '../../../../core/services/personal_fit_calculator.dart';

const _prefsKey = 'personal_priorities';

/// The nutrition priorities the user opted into, stored on the device by
/// enum name. Unknown names (a criterion removed in a later version) are
/// dropped on read.
class PersonalPrioritiesNotifier extends Notifier<Set<FitCriterion>> {
  @override
  Set<FitCriterion> build() {
    final saved = ref.watch(sharedPreferencesProvider).getStringList(_prefsKey);
    if (saved == null) return const {};
    final byName = FitCriterion.values.asNameMap();
    return Set.unmodifiable(saved.map((n) => byName[n]).nonNulls);
  }

  void toggle(FitCriterion criterion) {
    final next = state.contains(criterion)
        ? state.difference({criterion})
        : state.union({criterion});
    state = Set.unmodifiable(next);
    ref.read(sharedPreferencesProvider).setStringList(_prefsKey, [
      for (final c in next) c.name,
    ]);
  }
}

final personalPrioritiesProvider =
    NotifierProvider<PersonalPrioritiesNotifier, Set<FitCriterion>>(
      PersonalPrioritiesNotifier.new,
    );
