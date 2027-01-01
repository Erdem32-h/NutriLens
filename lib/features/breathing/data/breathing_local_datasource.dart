import 'package:drift/drift.dart';

import '../../../config/drift/app_database.dart';

/// Completed breathing sets, one row per user and day. On this device only.
class BreathingLocalDataSource {
  final AppDatabase _db;

  const BreathingLocalDataSource(this._db);

  Future<int> setsOn(String userId, String day) async {
    final row =
        await (_db.select(_db.breathingLogs)
              ..where((t) => t.userId.equals(userId) & t.day.equals(day)))
            .getSingleOrNull();
    return row?.sets ?? 0;
  }

  /// Returns the day's new total.
  Future<int> addSet(String userId, String day) => _db.transaction(() async {
    final sets = await setsOn(userId, day) + 1;
    await _db
        .into(_db.breathingLogs)
        .insertOnConflictUpdate(
          BreathingLogsCompanion.insert(userId: userId, day: day, sets: sets),
        );
    return sets;
  });

  Future<int> countDays(String userId) async {
    final rows = await (_db.select(
      _db.breathingLogs,
    )..where((t) => t.userId.equals(userId))).get();
    return rows.length;
  }

  /// Guest → account. On a same-day conflict the account's row wins; guest
  /// rows are always deleted so they cannot leak to a later guest.
  Future<void> reassignOwner({
    required String fromUserId,
    required String toUserId,
  }) => _db.transaction(() async {
    final rows = await (_db.select(
      _db.breathingLogs,
    )..where((t) => t.userId.equals(fromUserId))).get();
    for (final row in rows) {
      await _db
          .into(_db.breathingLogs)
          .insert(
            row.copyWith(userId: toUserId),
            mode: InsertMode.insertOrIgnore,
          );
    }
    await deleteFor(fromUserId);
  });

  Future<void> deleteFor(String userId) async {
    await (_db.delete(
      _db.breathingLogs,
    )..where((t) => t.userId.equals(userId))).go();
  }
}
