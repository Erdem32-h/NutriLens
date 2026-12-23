import '../../../product/domain/entities/nutriments_entity.dart';
import '../../../product/domain/entities/product_entity.dart';
import '../entities/meal_entry_entity.dart';
import 'meal_defaults.dart';

const _maxNameLength = 60;

/// The newest of each meal that reads the same to the user, newest first.
/// [meals] must already be sorted newest first, as the diary returns them.
List<MealEntryEntity> recentDistinctMeals(
  List<MealEntryEntity> meals, {
  required String Function(MealEntryEntity meal) labelOf,
  int limit = 6,
}) {
  final seen = <String>{};
  return meals
      .where((meal) => seen.add(labelOf(meal).trim().toLowerCase()))
      .take(limit)
      .toList();
}

/// [source] eaten again at [now]. Built field by field instead of with
/// `copyWith`, which cannot clear the sync state and timestamps of the old
/// entry. The photo file is shared on purpose: deleting a meal never deletes
/// its file.
MealEntryEntity repeatMeal(
  MealEntryEntity source, {
  required String id,
  required String userId,
  required DateTime now,
}) {
  final defaults = mealDefaultsFor(now);
  return MealEntryEntity(
    id: id,
    userId: userId,
    photoThumbnailPath: source.photoThumbnailPath,
    mealName: isDefaultMealName(source.mealName)
        ? defaults.name
        : source.mealName,
    brand: source.brand,
    mealType: defaults.type,
    capturedAt: now,
    ingredientsText: source.ingredientsText,
    nutriments: source.nutriments,
    calories: source.calories,
    hpScore: source.hpScore,
    confidence: source.confidence,
    portionGrams: source.portionGrams,
    aiRawJson: source.aiRawJson,
  );
}

/// [amount] grams (or ml) of a scanned product. Product values are per 100 g,
/// and so is its score, which is why the score is not scaled.
MealEntryEntity mealFromProduct(
  ProductEntity product, {
  required int amount,
  required String id,
  required String userId,
  required DateTime now,
}) {
  final nutriments = product.nutriments.scaled(amount / 100);
  return MealEntryEntity(
    id: id,
    userId: userId,
    mealName: product.productName ?? product.barcode,
    brand: product.brands ?? kReadyMadeBrands.first,
    mealType: mealDefaultsFor(now).type,
    capturedAt: now,
    ingredientsText: product.ingredientsText,
    nutriments: nutriments,
    calories: nutriments.energyKcal ?? 0,
    hpScore: product.calculatedHpScore,
    portionGrams: amount,
  );
}

/// Cuts by code point, so an emoji at the edge is not split in half.
String _shorten(String text) {
  final runes = text.runes;
  if (runes.length <= _maxNameLength) return text;
  return '${String.fromCharCodes(runes.take(_maxNameLength - 1)).trimRight()}…';
}

/// A meal the user described in words, with the values estimated for it.
MealEntryEntity mealFromText(
  String text, {
  required MealType type,
  required NutrimentsEntity nutriments,
  required int portionGrams,
  required double? hpScore,
  required String id,
  required String userId,
  required DateTime now,
}) {
  final description = text.trim().replaceAll(RegExp(r'\s+'), ' ');
  return MealEntryEntity(
    id: id,
    userId: userId,
    mealName: _shorten(description),
    mealType: type,
    capturedAt: now,
    ingredientsText: description,
    nutriments: nutriments,
    calories: nutriments.energyKcal ?? 0,
    hpScore: hpScore,
    portionGrams: portionGrams,
  );
}
