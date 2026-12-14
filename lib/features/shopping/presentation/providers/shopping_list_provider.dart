import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../config/drift/app_database.dart';
import '../../../../core/constants/product_categories.dart';
import '../../../../core/providers/locale_provider.dart';
import '../../../../core/services/alternative_ranker.dart';
import '../../../../core/services/personal_fit_calculator.dart';
import '../../../product/domain/entities/nutriments_entity.dart';
import '../../../product/presentation/providers/product_provider.dart';
import '../../../profile/presentation/providers/health_filters_provider.dart';
import '../../../profile/presentation/providers/personal_priorities_provider.dart';
import '../../data/shopping_list_local_datasource.dart';
import '../../domain/shopping_budget_calculator.dart';
import '../../domain/shopping_list_summary.dart';

const String kDefaultShoppingList = 'default';
const String _kShoppingListsKey = 'shopping_lists_v1';
const String _kShoppingItemListsKey = 'shopping_item_lists_v1';
const String _kWeeklyBudgetKey = 'shopping_weekly_budget_try_v1';

class ShoppingListsNotifier extends Notifier<List<String>> {
  @override
  List<String> build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final saved = prefs.getStringList(_kShoppingListsKey) ?? const [];
    final out = <String>[kDefaultShoppingList];
    for (final name in saved) {
      if (name.trim().isNotEmpty && !out.contains(name)) out.add(name);
    }
    return out;
  }

  Future<void> addList(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty || state.contains(trimmed)) return;
    final next = [...state, trimmed];
    state = next;
    await ref
        .read(sharedPreferencesProvider)
        .setStringList(
          _kShoppingListsKey,
          next.where((n) => n != kDefaultShoppingList).toList(),
        );
  }
}

final shoppingListsProvider =
    NotifierProvider<ShoppingListsNotifier, List<String>>(
      ShoppingListsNotifier.new,
    );

/// Maps shopping item id -> list name (missing key implies [kDefaultShoppingList]).
class ShoppingItemListMapNotifier extends Notifier<Map<String, String>> {
  @override
  Map<String, String> build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final raw = prefs.getString(_kShoppingItemListsKey);
    if (raw == null || raw.isEmpty) return const {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map((k, v) => MapEntry(k, v.toString()));
    } catch (_) {
      return const {};
    }
  }

  Future<void> assign(String itemId, String listName) async {
    if (listName == kDefaultShoppingList) return;
    final next = {...state, itemId: listName};
    state = next;
    await ref
        .read(sharedPreferencesProvider)
        .setString(_kShoppingItemListsKey, jsonEncode(next));
  }
}

final shoppingItemListMapProvider =
    NotifierProvider<ShoppingItemListMapNotifier, Map<String, String>>(
      ShoppingItemListMapNotifier.new,
    );

class ActiveShoppingListNotifier extends Notifier<String> {
  @override
  String build() => kDefaultShoppingList;

  void select(String name) => state = name;
}

final activeShoppingListProvider =
    NotifierProvider<ActiveShoppingListNotifier, String>(
      ActiveShoppingListNotifier.new,
    );

class WeeklyBudgetNotifier extends Notifier<double?> {
  @override
  double? build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final v = prefs.getDouble(_kWeeklyBudgetKey);
    return (v != null && v > 0) ? v : null;
  }

  Future<void> setBudget(double? value) async {
    final normalized = (value != null && value > 0) ? value : null;
    state = normalized;
    final prefs = ref.read(sharedPreferencesProvider);
    if (normalized == null) {
      await prefs.remove(_kWeeklyBudgetKey);
    } else {
      await prefs.setDouble(_kWeeklyBudgetKey, normalized);
    }
  }
}

final weeklyBudgetProvider = NotifierProvider<WeeklyBudgetNotifier, double?>(
  WeeklyBudgetNotifier.new,
);

final shoppingListDatasourceProvider = Provider<ShoppingListLocalDatasource>((
  ref,
) {
  return ShoppingListLocalDatasource(ref.watch(appDatabaseProvider));
});

final _allShoppingListItemsProvider = StreamProvider<List<ShoppingListItemRow>>(
  (ref) {
    return ref.watch(shoppingListDatasourceProvider).watchAll();
  },
);

final shoppingListItemsProvider =
    Provider<AsyncValue<List<ShoppingListItemRow>>>((ref) {
      final allAsync = ref.watch(_allShoppingListItemsProvider);
      final active = ref.watch(activeShoppingListProvider);
      final map = ref.watch(shoppingItemListMapProvider);
      return allAsync.whenData(
        (rows) => rows
            .where((r) => (map[r.id] ?? kDefaultShoppingList) == active)
            .toList(),
      );
    });

/// Top 3 personally ranked community products for a canonical [category].
final categoryRecommendationsProvider =
    FutureProvider.family<List<RankedAlternative>, String>((
      ref,
      category,
    ) async {
      final source = ref.watch(communityProductSourceProvider);
      final priorities = ref.watch(personalPrioritiesProvider);
      final thresholds = ref.watch(personalThresholdsProvider);
      final filters = ref.watch(healthFiltersProvider);

      final candidates = await source.getTopByCategory(
        category: category,
        limit: 25,
      );
      return AlternativeRanker.rank(
        candidates: candidates,
        priorities: priorities,
        activeAllergens: filters.allergens,
        activeDiets: filters.diets,
        activeOils: filters.oils,
        activeChemicals: filters.chemicals,
        thresholds: thresholds,
        limit: 3,
      );
    });

/// Health summary of the current shopping list, evaluating cached local
/// product details for barcoded entries so allergen/diet conflicts are always
/// surfaced ahead of the average HP Score.
final shoppingListSummaryProvider = FutureProvider<ShoppingListSummary>((
  ref,
) async {
  final items = ref.watch(shoppingListItemsProvider).asData?.value ?? const [];
  if (items.isEmpty) {
    return const ShoppingListSummary(
      totalCount: 0,
      checkedCount: 0,
      scoredCount: 0,
      averageHpScore: null,
      unsuitableCount: 0,
    );
  }

  final db = ref.watch(appDatabaseProvider);
  final priorities = ref.watch(personalPrioritiesProvider);
  final thresholds = ref.watch(personalThresholdsProvider);
  final filters = ref.watch(healthFiltersProvider);

  final barcodes = items
      .map((e) => e.barcode)
      .whereType<String>()
      .toSet()
      .toList();

  final productMap = <String, FoodProduct>{};
  if (barcodes.isNotEmpty) {
    final rows = await (db.select(
      db.foodProducts,
    )..where((t) => t.barcode.isIn(barcodes))).get();
    for (final r in rows) {
      productMap[r.barcode] = r;
    }
  }

  final summaryItems = <ShoppingSummaryItem>[];
  for (final item in items) {
    var fitLevel = FitLevel.unknown;
    final cached = item.barcode != null ? productMap[item.barcode!] : null;
    if (cached != null) {
      final fit = PersonalFitCalculator.evaluate(
        per100g: _nutrimentsFromJson(cached.nutriments),
        priorities: priorities,
        ingredientsText: cached.ingredientsText,
        additivesTags: _stringListFromJson(cached.additivesTags),
        isBeverage: ProductCategories.beverages.contains(cached.categoriesTags),
        activeAllergens: filters.allergens,
        activeDiets: filters.diets,
        activeOils: filters.oils,
        activeChemicals: filters.chemicals,
        thresholds: thresholds,
      );
      fitLevel = fit.level;
    }
    summaryItems.add(
      ShoppingSummaryItem(
        checked: item.checked,
        hpScore: item.hpScore ?? cached?.hpScore,
        fitLevel: fitLevel,
        priceTry: item.priceTry,
      ),
    );
  }
  return ShoppingListSummary.compute(summaryItems);
});

/// Per-item budget efficiency metrics (10 g protein / 10 g fiber cost) keyed
/// by item id, computed from cached local product nutriments + user price.
final shoppingListBudgetsProvider =
    FutureProvider<Map<String, ItemBudgetMetrics>>((ref) async {
      final items =
          ref.watch(shoppingListItemsProvider).asData?.value ?? const [];
      final priced = items
          .where((e) => e.priceTry != null && e.priceTry! > 0)
          .toList();
      if (priced.isEmpty) return const {};

      final barcodes = priced
          .map((e) => e.barcode)
          .whereType<String>()
          .toSet()
          .toList();
      final productMap = <String, FoodProduct>{};
      if (barcodes.isNotEmpty) {
        final db = ref.watch(appDatabaseProvider);
        final rows = await (db.select(
          db.foodProducts,
        )..where((t) => t.barcode.isIn(barcodes))).get();
        for (final r in rows) {
          productMap[r.barcode] = r;
        }
      }

      final out = <String, ItemBudgetMetrics>{};
      for (final item in priced) {
        final cached = item.barcode != null ? productMap[item.barcode!] : null;
        final nutriments = _nutrimentsFromJson(cached?.nutriments);
        final m = ItemBudgetMetrics.compute(
          priceTry: item.priceTry,
          proteinPer100g: nutriments.proteins,
          fiberPer100g: nutriments.fiber,
        );
        if (m != null) out[item.id] = m;
      }
      return out;
    });

NutrimentsEntity _nutrimentsFromJson(String? raw) {
  if (raw == null || raw.isEmpty) return const NutrimentsEntity();
  try {
    final m = jsonDecode(raw) as Map<String, dynamic>;
    double? numOf(String k) => (m[k] as num?)?.toDouble();
    return NutrimentsEntity(
      energyKcal: numOf('energyKcal') ?? numOf('energy_kcal'),
      fat: numOf('fat'),
      saturatedFat: numOf('saturatedFat') ?? numOf('saturated_fat'),
      sugars: numOf('sugars'),
      salt: numOf('salt'),
      fiber: numOf('fiber'),
      proteins: numOf('proteins'),
    );
  } catch (_) {
    return const NutrimentsEntity();
  }
}

List<String> _stringListFromJson(String? raw) {
  if (raw == null || raw.isEmpty) return const [];
  try {
    return (jsonDecode(raw) as List).map((e) => e.toString()).toList();
  } catch (_) {
    return const [];
  }
}
