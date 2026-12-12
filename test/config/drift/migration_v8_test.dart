import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/config/drift/app_database.dart';

import 'generated_migrations/schema.dart';
import 'generated_migrations/schema_v7.dart' as v7;

void main() {
  test('sema surumu 8', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    expect(db.schemaVersion, 8);
    expect(await db.select(db.shoppingListItems).get(), isEmpty);
  });

  group('v7 -> v8 migration (drift SchemaVerifier)', () {
    late SchemaVerifier verifier;

    setUpAll(() {
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
      verifier = SchemaVerifier(GeneratedHelper());
    });

    test('v7den v8e yukseltme SchemaMismatch atmadan tamamlanir', () async {
      final connection = await verifier.startAt(7);
      final db = AppDatabase.forTesting(connection);
      addTearDown(db.close);

      await verifier.migrateAndValidate(db, 8);
    });

    test(
      'v7 verisi korunur, shopping_list_items bos ve yazilabilir gelir',
      () async {
        final schema = await verifier.schemaAt(7);
        addTearDown(schema.close);

        final oldDb = v7.DatabaseAtV7(schema.newConnection());
        await oldDb
            .into(oldDb.fastingDays)
            .insert(
              v7.FastingDaysCompanion.insert(
                userId: 'guest',
                day: '2027-02-08',
              ),
            );
        await oldDb.close();

        final db = AppDatabase.forTesting(schema.newConnection());
        addTearDown(db.close);
        await verifier.migrateAndValidate(db, 8);

        final row = await db.select(db.fastingDays).getSingle();
        expect(row.day, '2027-02-08');

        expect(await db.select(db.shoppingListItems).get(), isEmpty);
        await db
            .into(db.shoppingListItems)
            .insert(
              ShoppingListItemsCompanion.insert(
                id: 'item1',
                freeText: 'süt',
                category: const Value('sut'),
              ),
            );
        final saved = await db.select(db.shoppingListItems).getSingle();
        expect(saved.freeText, 'süt');
        expect(saved.category, 'sut');
        expect(saved.checked, isFalse);
      },
    );
  });
}
