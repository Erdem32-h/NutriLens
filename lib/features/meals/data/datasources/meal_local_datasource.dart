import 'package:drift/drift.dart';

import '../../../../config/drift/app_database.dart';
import '../../../../core/error/exceptions.dart';
import '../../../product/data/models/nutriments_dto.dart';
import '../../domain/entities/meal_entry_entity.dart';

abstract interface class MealLocalDataSource {
  Future<void> saveMeal(MealEntryEntity meal);
  Future<List<MealEntryEntity>> getMeals({
    required String userId,
    int limit = 100,
  });
  Future<double> totalCalories({
    required String userId,
    required DateTime from,
    required DateTime to,
  });

  /// Aralıktaki tam öğün satırları — kalori grafiğinin bucket'laması
  /// ham veriye ihtiyaç duyar; [totalCalories] yalnızca toplam döndürür.
  Future<List<MealEntryEntity>> getMealsInRange({
    required String userId,
    required DateTime from,
    required DateTime to,
  });

  Future<void> deleteMeal(String id);

  /// Total rows belonging to [userId]. Used by the guest→register
  /// migration prompt to tell the user how many meals would move.
  Future<int> countByUser(String userId);

  /// Re-key all rows owned by [fromUserId] to [toUserId]. Used during
  /// the guest→register migration so the new account inherits the
  /// data the user accumulated while browsing as a guest.
  Future<void> reassignOwner({
    required String fromUserId,
    required String toUserId,
  });

  /// Meals not yet mirrored to the cloud (syncStatus != 'synced'). Used by
  /// the premium cloud-sync to find rows still pending upload.
  Future<List<MealEntryEntity>> getUnsyncedMeals(String userId);

  /// Single meal by id, or null. Used by the cloud-pull merge to compare
  /// local vs cloud `updatedAt` (last-write-wins).
  Future<MealEntryEntity?> getMealById(String id);

  /// Flag a meal as cloud-synced without bumping `updatedAt` (so the
  /// last-write-wins comparison on the next pull stays correct).
  Future<void> markSynced(String id);
}

final class MealLocalDataSourceImpl implements MealLocalDataSource {
  final AppDatabase _db;

  const MealLocalDataSourceImpl(this._db);

  @override
  Future<void> saveMeal(MealEntryEntity meal) async {
    try {
      await _db
          .into(_db.mealEntries)
          .insertOnConflictUpdate(
            MealEntriesCompanion.insert(
              id: meal.id,
              userId: meal.userId,
              mealName: meal.mealName,
              mealType: meal.mealType.name,
              capturedAt: meal.capturedAt,
              photoThumbnailPath: Value(meal.photoThumbnailPath),
              brand: Value(meal.brand),
              ingredientsText: Value(meal.ingredientsText),
              nutriments: Value(NutrimentsDto.toJsonString(meal.nutriments)),
              calories: Value(meal.calories),
              hpScore: Value(meal.hpScore),
              confidence: Value(meal.confidence),
              portionGrams: Value(meal.portionGrams),
              aiRawJson: Value(meal.aiRawJson),
              syncStatus: Value(meal.syncStatus),
              // Preserve an explicit timestamp (cloud-pull passes the row's
              // own updatedAt so last-write-wins stays correct); fresh local
              // saves leave it null and get "now".
              updatedAt: Value(meal.updatedAt ?? DateTime.now()),
            ),
          );
    } catch (e) {
      throw CacheException('Failed to save meal: $e');
    }
  }

  @override
  Future<List<MealEntryEntity>> getMeals({
    required String userId,
    int limit = 100,
  }) async {
    try {
      final query = _db.select(_db.mealEntries)
        ..where((t) => t.userId.equals(userId))
        ..orderBy([(t) => OrderingTerm.desc(t.capturedAt)])
        ..limit(limit);

      final rows = await query.get();
      return rows.map(_fromRow).toList();
    } catch (e) {
      throw CacheException('Failed to read meals: $e');
    }
  }

  @override
  Future<double> totalCalories({
    required String userId,
    required DateTime from,
    required DateTime to,
  }) async {
    try {
      final sumExpr = _db.mealEntries.calories.sum();
      final query = _db.selectOnly(_db.mealEntries)
        ..addColumns([sumExpr])
        ..where(
          _db.mealEntries.userId.equals(userId) &
              _db.mealEntries.capturedAt.isBiggerOrEqualValue(from) &
              _db.mealEntries.capturedAt.isSmallerThanValue(to),
        );
      final row = await query.getSingle();
      return row.read<double>(sumExpr) ?? 0.0;
    } catch (e) {
      throw CacheException('Failed to summarize meal calories: $e');
    }
  }

  @override
  Future<List<MealEntryEntity>> getMealsInRange({
    required String userId,
    required DateTime from,
    required DateTime to,
  }) async {
    try {
      final rows =
          await (_db.select(_db.mealEntries)..where(
                (t) =>
                    t.userId.equals(userId) &
                    t.capturedAt.isBiggerOrEqualValue(from) &
                    t.capturedAt.isSmallerThanValue(to),
              ))
              .get();
      return rows.map(_fromRow).toList();
    } catch (e) {
      throw CacheException('Failed to read meals in range: $e');
    }
  }

  @override
  Future<void> deleteMeal(String id) async {
    try {
      await (_db.delete(_db.mealEntries)..where((t) => t.id.equals(id))).go();
    } catch (e) {
      throw CacheException('Failed to delete meal: $e');
    }
  }

  @override
  Future<int> countByUser(String userId) async {
    try {
      return await _db.mealEntries
          .count(where: (t) => t.userId.equals(userId))
          .getSingle();
    } catch (e) {
      throw CacheException('Failed to count meals: $e');
    }
  }

  @override
  Future<void> reassignOwner({
    required String fromUserId,
    required String toUserId,
  }) async {
    try {
      await (_db.update(_db.mealEntries)
            ..where((t) => t.userId.equals(fromUserId)))
          .write(MealEntriesCompanion(userId: Value(toUserId)));
    } catch (e) {
      throw CacheException('Failed to reassign meals: $e');
    }
  }

  @override
  Future<List<MealEntryEntity>> getUnsyncedMeals(String userId) async {
    try {
      final query = _db.select(_db.mealEntries)
        ..where(
          (t) => t.userId.equals(userId) & t.syncStatus.equals('synced').not(),
        );
      final rows = await query.get();
      return rows.map(_fromRow).toList();
    } catch (e) {
      throw CacheException('Failed to read unsynced meals: $e');
    }
  }

  @override
  Future<MealEntryEntity?> getMealById(String id) async {
    try {
      final row = await (_db.select(
        _db.mealEntries,
      )..where((t) => t.id.equals(id))).getSingleOrNull();
      return row == null ? null : _fromRow(row);
    } catch (e) {
      throw CacheException('Failed to read meal: $e');
    }
  }

  @override
  Future<void> markSynced(String id) async {
    try {
      await (_db.update(_db.mealEntries)..where((t) => t.id.equals(id))).write(
        const MealEntriesCompanion(syncStatus: Value('synced')),
      );
    } catch (e) {
      throw CacheException('Failed to mark meal synced: $e');
    }
  }

  MealEntryEntity _fromRow(MealEntry row) {
    return MealEntryEntity(
      id: row.id,
      userId: row.userId,
      photoThumbnailPath: row.photoThumbnailPath,
      mealName: row.mealName,
      brand: row.brand,
      mealType: mealTypeFromString(row.mealType),
      capturedAt: row.capturedAt,
      ingredientsText: row.ingredientsText,
      nutriments: NutrimentsDto.fromJsonString(row.nutriments),
      calories: row.calories,
      hpScore: row.hpScore,
      confidence: row.confidence,
      portionGrams: row.portionGrams,
      aiRawJson: row.aiRawJson,
      syncStatus: row.syncStatus,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    );
  }
}
