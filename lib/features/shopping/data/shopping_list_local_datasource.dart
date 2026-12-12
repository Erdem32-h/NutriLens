import 'package:drift/drift.dart';

import '../../../config/drift/app_database.dart';
import '../../product/domain/entities/product_entity.dart';

/// Local Drift persistence for Smart Shopping List items (Faz C).
class ShoppingListLocalDatasource {
  final AppDatabase _db;

  const ShoppingListLocalDatasource(this._db);

  Stream<List<ShoppingListItemRow>> watchAll() {
    final q = _db.select(_db.shoppingListItems)
      ..orderBy([
        (t) => OrderingTerm.asc(t.checked),
        (t) => OrderingTerm.desc(t.addedAt),
      ]);
    return q.watch();
  }

  Future<String> addFreeText(String text, {String? category}) async {
    final id = _newId();
    await _db
        .into(_db.shoppingListItems)
        .insert(
          ShoppingListItemsCompanion.insert(
            id: id,
            freeText: text.trim(),
            category: Value(category),
          ),
        );
    return id;
  }

  Future<String> addProduct(ProductEntity product) async {
    final existing =
        await (_db.select(_db.shoppingListItems)
              ..where((t) => t.barcode.equals(product.barcode))
              ..limit(1))
            .getSingleOrNull();
    if (existing != null) {
      await (_db.update(
        _db.shoppingListItems,
      )..where((t) => t.id.equals(existing.id))).write(
        ShoppingListItemsCompanion(
          checked: const Value(false),
          hpScore: Value(product.calculatedHpScore),
          category: Value(product.category ?? existing.category),
        ),
      );
      return existing.id;
    }

    final id = _newId();
    await _db
        .into(_db.shoppingListItems)
        .insert(
          ShoppingListItemsCompanion.insert(
            id: id,
            barcode: Value(product.barcode),
            freeText: product.productName?.trim().isNotEmpty == true
                ? product.productName!.trim()
                : product.barcode,
            category: Value(product.category),
            hpScore: Value(product.calculatedHpScore),
          ),
        );
    return id;
  }

  Future<void> toggleChecked(String id, bool checked) async {
    await (_db.update(_db.shoppingListItems)..where((t) => t.id.equals(id)))
        .write(ShoppingListItemsCompanion(checked: Value(checked)));
  }

  Future<void> updatePrice(String id, double? priceTry) async {
    final normalized = (priceTry != null && priceTry > 0) ? priceTry : null;
    await (_db.update(_db.shoppingListItems)..where((t) => t.id.equals(id)))
        .write(ShoppingListItemsCompanion(priceTry: Value(normalized)));
  }

  Future<void> bindToProduct(String id, ProductEntity product) async {
    await (_db.update(
      _db.shoppingListItems,
    )..where((t) => t.id.equals(id))).write(
      ShoppingListItemsCompanion(
        barcode: Value(product.barcode),
        freeText: Value(
          product.productName?.trim().isNotEmpty == true
              ? product.productName!.trim()
              : product.barcode,
        ),
        category: Value(product.category),
        hpScore: Value(product.calculatedHpScore),
      ),
    );
  }

  Future<void> delete(String id) async {
    await (_db.delete(
      _db.shoppingListItems,
    )..where((t) => t.id.equals(id))).go();
  }

  Future<void> clearChecked() async {
    await (_db.delete(
      _db.shoppingListItems,
    )..where((t) => t.checked.equals(true))).go();
  }

  static int _seq = 0;
  static String _newId() =>
      'shop_${DateTime.now().microsecondsSinceEpoch}_${_seq++}';
}
