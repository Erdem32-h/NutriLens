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

  CounterfeitEntity row(
    String id,
    String brand, {
    String? barcode,
    String product = 'Ürün',
  }) => CounterfeitEntity(
    id: id,
    brandName: brand,
    productName: product,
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

  Future<bool> hit(String? brand, String? product) async =>
      await ds.findMatch(barcode: '1', brand: brand, productName: product) !=
      null;

  test('marka yalnız tam adla eşleşir, şirket eki fark etmez', () async {
    await ds.replaceAll([row('1', 'Yeti Gıda San. ve Tic. Ltd. Şti.')]);
    expect(await hit('Eti', 'Ürün'), isFalse);
    expect(await hit('YETİ', 'Ürün'), isTrue);
    expect(await hit('Eti, Yeti', 'Ürün'), isTrue);
    expect(await hit('Öz Yeti', 'Ürün'), isFalse);
    expect(await hit(' , ', 'Ürün'), isFalse);
  });

  test('listedeki markanın başka ürünü suçlanmaz', () async {
    await ds.replaceAll([row('1', 'Marka', product: 'TEREYAĞI')]);
    expect(await hit('Marka', 'Köy Tereyağı 500 g'), isTrue);
    expect(await hit('Marka', 'Yarım Yağlı Süt'), isFalse);
    expect(await hit('Marka', null), isFalse);
    expect(await hit('Başka', 'Tereyağı'), isFalse);
  });

  test('ürün adı kelime olarak aranır', () async {
    await ds.replaceAll([row('1', 'Marka', product: 'Bal')]);
    expect(await hit('Marka', 'Balık Kroket'), isFalse);
    expect(await hit('Marka', 'Süzme Bal'), isTrue);
  });
}
