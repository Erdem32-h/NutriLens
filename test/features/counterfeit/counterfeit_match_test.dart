import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/config/drift/app_database.dart';
import 'package:nutrilens/features/counterfeit/data/datasources/counterfeit_local_datasource.dart';
import 'package:nutrilens/features/counterfeit/domain/entities/counterfeit_entity.dart';

void main() {
  late AppDatabase db;
  late CounterfeitLocalDataSourceImpl ds;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    ds = CounterfeitLocalDataSourceImpl(db);
  });
  tearDown(() => db.close());

  CounterfeitEntity row(String id, String brand, {String? barcode}) =>
      CounterfeitEntity(
        id: id,
        brandName: brand,
        productName: 'Ürün',
        violationType: 'Tağşiş',
        barcode: barcode,
      );

  test('aynı barkod listede iki kez geçse de eşleşir', () async {
    await ds.replaceAll([
      row('1', 'Marka', barcode: '869'),
      row('2', 'Marka', barcode: '869'),
    ]);
    expect(await ds.findMatch(barcode: '869'), isNotNull);
  });

  test('marka yalnız tam kelimeyle eşleşir', () async {
    await ds.replaceAll([row('1', 'Yeti Gıda'), row('2', '')]);
    expect(await ds.findMatch(barcode: '1', brand: 'Eti'), isNull);
    expect(await ds.findMatch(barcode: '1', brand: 'YETİ'), isNotNull);
    expect(await ds.findMatch(barcode: '1', brand: 'Eti, Yeti'), isNotNull);
    expect(await ds.findMatch(barcode: '1', brand: ' , '), isNull);
  });
}
