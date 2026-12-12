import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/config/drift/app_database.dart';

import 'generated_migrations/schema.dart';
import 'generated_migrations/schema_v9.dart' as v9;

void main() {
  test('sema surumu 10', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    expect(db.schemaVersion, 10);
    expect(await db.select(db.weightEntries).get(), isEmpty);
  });

  group('v9 -> v10 migration (drift SchemaVerifier)', () {
    late SchemaVerifier verifier;

    setUpAll(() {
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
      verifier = SchemaVerifier(GeneratedHelper());
    });

    test('kayitli kilo gecmisin ilk noktasi olur', () async {
      final schema = await verifier.schemaAt(9);
      addTearDown(schema.close);

      // Local 23:30 — a UTC-based date would land on the wrong day in some
      // zones, so this pins the 'localtime' conversion.
      final updatedAt = DateTime(2026, 11, 20, 23, 30);
      final oldDb = v9.DatabaseAtV9(schema.newConnection());
      await oldDb
          .into(oldDb.userMetrics)
          .insert(
            v9.UserMetricsCompanion.insert(
              userId: 'u1',
              sex: 'male',
              birthYear: 1990,
              heightCm: 180,
              weightKg: 85,
              targetWeightKg: const Value(75),
              activityLevel: 'light',
              updatedAt: updatedAt.millisecondsSinceEpoch ~/ 1000,
            ),
          );
      await oldDb.close();

      final db = AppDatabase.forTesting(schema.newConnection());
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 10);

      final row = await db.select(db.weightEntries).getSingle();
      expect(row.userId, 'u1');
      expect(row.day, '2026-11-20');
      expect(row.weightKg, 85);
      expect(row.targetWeightKg, 75);
    });

    test('v3ten dogrudan yukseltme calisir', () async {
      final connection = await verifier.startAt(3);
      final db = AppDatabase.forTesting(connection);
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 10);
    });
  });
}
