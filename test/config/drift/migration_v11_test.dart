import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/config/drift/app_database.dart';

import 'generated_migrations/schema.dart';
import 'generated_migrations/schema_v10.dart' as v10;

void main() {
  test('sema surumu 11', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    expect(db.schemaVersion, 11);
    expect(await db.select(db.breathingLogs).get(), isEmpty);
  });

  group('v10 -> v11 migration (drift SchemaVerifier)', () {
    late SchemaVerifier verifier;

    setUpAll(() {
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
      verifier = SchemaVerifier(GeneratedHelper());
    });

    test('eski kayitlar durur, nefes tablosu eklenir', () async {
      final schema = await verifier.schemaAt(10);
      addTearDown(schema.close);
      final oldDb = v10.DatabaseAtV10(schema.newConnection());
      await oldDb
          .into(oldDb.waterLogs)
          .insert(
            v10.WaterLogsCompanion.insert(
              userId: 'u1',
              day: '2026-12-31',
              goalGlasses: 8,
            ),
          );
      await oldDb.close();

      final db = AppDatabase.forTesting(schema.newConnection());
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 11);

      expect((await db.select(db.waterLogs).getSingle()).day, '2026-12-31');
      expect(await db.select(db.breathingLogs).get(), isEmpty);
    });

    test('v3ten dogrudan yukseltme calisir', () async {
      final db = AppDatabase.forTesting(await verifier.startAt(3));
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 11);
    });
  });
}
