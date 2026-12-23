import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../../config/drift/app_database.dart';
import '../../../../core/services/ingredient_change_detector.dart';
import '../../domain/entities/product_entity.dart';

/// Local Drift persistence for favorite product snapshots (Faz D).
class ProductSnapshotLocalDatasource {
  final AppDatabase _db;

  const ProductSnapshotLocalDatasource(this._db);

  Future<void> saveFromProduct(
    ProductEntity product, {
    String source = 'Open Food Facts',
  }) async {
    // Without an ingredient list there is no baseline: once somebody filled
    // it in, every ingredient would be reported as a recipe change.
    if (!product.hasIngredients) return;
    await _db
        .into(_db.productSnapshots)
        .insertOnConflictUpdate(
          ProductSnapshotsCompanion.insert(
            barcode: product.barcode,
            takenAt: Value(DateTime.now().toUtc()),
            ingredientsText: Value(product.ingredientsText),
            sugars: Value(product.nutriments.sugars),
            salt: Value(product.nutriments.salt),
            saturatedFat: Value(product.nutriments.saturatedFat),
            additivesTags: Value(jsonEncode(product.additivesTags)),
            allergensTags: Value(jsonEncode(product.allergensTags)),
            source: Value(source),
          ),
        );
  }

  Future<ProductSnapshotData?> getByBarcode(String barcode) async {
    final row =
        await (_db.select(_db.productSnapshots)
              ..where((t) => t.barcode.equals(barcode))
              ..limit(1))
            .getSingleOrNull();
    if (row == null) return null;
    return ProductSnapshotData(
      barcode: row.barcode,
      takenAt: row.takenAt,
      ingredientsText: row.ingredientsText,
      sugars: row.sugars,
      salt: row.salt,
      saturatedFat: row.saturatedFat,
      additivesTags: _decodeList(row.additivesTags),
      allergensTags: _decodeList(row.allergensTags),
      source: row.source,
    );
  }

  Future<void> delete(String barcode) async {
    await (_db.delete(
      _db.productSnapshots,
    )..where((t) => t.barcode.equals(barcode))).go();
  }

  static List<String> _decodeList(String raw) {
    try {
      return (jsonDecode(raw) as List).map((e) => e.toString()).toList();
    } catch (_) {
      return const [];
    }
  }
}
