import 'package:drift/drift.dart';

import '../../../config/drift/app_database.dart';
import '../../water/domain/water_day.dart' show waterDayKey;
import '../domain/weight_entry.dart';

/// Weight history. Every write also keeps `user_metrics.weight_kg` equal to
/// the newest entry, so the calorie target can never drift from the history.
abstract interface class WeightLocalDataSource {
  /// Ascending by day.
  Future<List<WeightEntry>> getAll(String userId);

  /// Upserts [now]'s day with [weightKg] under the current target.
  Future<void> log({
    required String userId,
    required DateTime now,
    required double weightKg,
  });

  /// Corrects the weight of an existing day; its target snapshot stays.
  Future<void> edit({
    required String userId,
    required String day,
    required double weightKg,
  });

  /// No-op on the only entry: the history always backs the profile weight.
  Future<void> delete({required String userId, required String day});

  /// Called after the metrics wizard saved `user_metrics`: logs [now]'s day
  /// when the weight or target differs from the newest entry.
  Future<void> recordMetrics({required String userId, required DateTime now});

  /// Guest → account. An account with its own history keeps it, matching
  /// `UserMetricsLocalDataSource.reassignOwner`; guest rows always go.
  Future<void> reassignOwner({
    required String fromUserId,
    required String toUserId,
  });

  Future<void> deleteFor(String userId);
}

final class WeightLocalDataSourceImpl implements WeightLocalDataSource {
  final AppDatabase _db;

  const WeightLocalDataSourceImpl(this._db);

  Future<UserMetric?> _metrics(String userId) => (_db.select(
    _db.userMetrics,
  )..where((t) => t.userId.equals(userId))).getSingleOrNull();

  Future<void> _upsert(
    String userId,
    DateTime now,
    double weightKg,
    double? targetWeightKg,
  ) => _db
      .into(_db.weightEntries)
      .insertOnConflictUpdate(
        WeightEntriesCompanion.insert(
          userId: userId,
          day: waterDayKey(now),
          weightKg: weightKg,
          targetWeightKg: Value(targetWeightKg),
        ),
      );

  Future<void> _syncMetrics(String userId) async {
    final entries = await getAll(userId);
    if (entries.isEmpty) return;
    await (_db.update(
      _db.userMetrics,
    )..where((t) => t.userId.equals(userId))).write(
      UserMetricsCompanion(
        weightKg: Value(entries.last.weightKg),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  @override
  Future<List<WeightEntry>> getAll(String userId) async {
    final rows =
        await (_db.select(_db.weightEntries)
              ..where((t) => t.userId.equals(userId))
              ..orderBy([(t) => OrderingTerm.asc(t.day)]))
            .get();
    return [
      for (final row in rows)
        WeightEntry(
          day: row.day,
          weightKg: row.weightKg,
          targetWeightKg: row.targetWeightKg,
        ),
    ];
  }

  @override
  Future<void> log({
    required String userId,
    required DateTime now,
    required double weightKg,
  }) => _db.transaction(() async {
    final target = (await _metrics(userId))?.targetWeightKg;
    await _upsert(userId, now, weightKg, target);
    await _syncMetrics(userId);
  });

  @override
  Future<void> edit({
    required String userId,
    required String day,
    required double weightKg,
  }) => _db.transaction(() async {
    await (_db.update(_db.weightEntries)
          ..where((t) => t.userId.equals(userId) & t.day.equals(day)))
        .write(WeightEntriesCompanion(weightKg: Value(weightKg)));
    await _syncMetrics(userId);
  });

  @override
  Future<void> delete({required String userId, required String day}) =>
      _db.transaction(() async {
        if ((await getAll(userId)).length < 2) return;
        await (_db.delete(
          _db.weightEntries,
        )..where((t) => t.userId.equals(userId) & t.day.equals(day))).go();
        await _syncMetrics(userId);
      });

  @override
  Future<void> recordMetrics({required String userId, required DateTime now}) =>
      _db.transaction(() async {
        final metrics = await _metrics(userId);
        if (metrics == null) return;
        final last = (await getAll(userId)).lastOrNull;
        if (last != null &&
            last.weightKg == metrics.weightKg &&
            last.targetWeightKg == metrics.targetWeightKg) {
          return;
        }
        await _upsert(userId, now, metrics.weightKg, metrics.targetWeightKg);
      });

  @override
  Future<void> reassignOwner({
    required String fromUserId,
    required String toUserId,
  }) => _db.transaction(() async {
    if ((await getAll(toUserId)).isEmpty) {
      await (_db.update(_db.weightEntries)
            ..where((t) => t.userId.equals(fromUserId)))
          .write(WeightEntriesCompanion(userId: Value(toUserId)));
    }
    await deleteFor(fromUserId);
  });

  @override
  Future<void> deleteFor(String userId) async {
    await (_db.delete(
      _db.weightEntries,
    )..where((t) => t.userId.equals(userId))).go();
  }
}
