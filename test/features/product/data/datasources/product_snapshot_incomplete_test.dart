import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/config/drift/app_database.dart';
import 'package:nutrilens/features/product/data/datasources/product_snapshot_local_datasource.dart';
import 'package:nutrilens/features/product/domain/entities/product_entity.dart';

void main() {
  test('a product without ingredients is not saved as a baseline', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final ds = ProductSnapshotLocalDatasource(db);

    await ds.saveFromProduct(
      const ProductEntity(barcode: '1', productName: 'Gofret'),
    );
    expect(await ds.getByBarcode('1'), isNull);

    await ds.saveFromProduct(
      const ProductEntity(barcode: '2', ingredientsText: 'yulaf'),
    );
    expect(await ds.getByBarcode('2'), isNotNull);
  });
}
