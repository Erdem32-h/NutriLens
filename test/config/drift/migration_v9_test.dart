import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/config/drift/app_database.dart';

import 'generated_migrations/schema.dart';
import 'generated_migrations/schema_v8.dart' as v8;

void main() {
  test('sema surumu 9', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    expect(db.schemaVersion, 9);
    expect(await db.select(db.productSnapshots).get(), isEmpty);
  });

  group('v8 -> v9 migration (drift SchemaVerifier)', () {
    late SchemaVerifier verifier;

    setUpAll(() {
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
      verifier = SchemaVerifier(GeneratedHelper());
    });

    test('v8den v9a yukseltme SchemaMismatch atmadan tamamlanir', () async {
      final connection = await verifier.startAt(8);
      final db = AppDatabase.forTesting(connection);
      addTearDown(db.close);

      await verifier.migrateAndValidate(db, 9);
    });

    test(
      'v8 verisi korunur, product_snapshots bos ve yazilabilir gelir',
      () async {
        final schema = await verifier.schemaAt(8);
        addTearDown(schema.close);

        final oldDb = v8.DatabaseAtV8(schema.newConnection());
        await oldDb
            .into(oldDb.shoppingListItems)
            .insert(
              v8.ShoppingListItemsCompanion.insert(
                id: 's1',
                freeText: 'süt',
                category: const Value('sut'),
              ),
            );
        await oldDb.close();

        final db = AppDatabase.forTesting(schema.newConnection());
        addTearDown(db.close);
        await verifier.migrateAndValidate(db, 9);

        final item = await db.select(db.shoppingListItems).getSingle();
        expect(item.freeText, 'süt');

        expect(await db.select(db.productSnapshots).get(), isEmpty);
        await db
            .into(db.productSnapshots)
            .insert(
              ProductSnapshotsCompanion.insert(
                barcode: '8690000000001',
                ingredientsText: const Value('süt'),
              ),
            );
        final snap = await db.select(db.productSnapshots).getSingle();
        expect(snap.barcode, '8690000000001');
      },
    );
  });
}
