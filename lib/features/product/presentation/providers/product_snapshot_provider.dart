import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/ingredient_change_detector.dart';
import '../../data/datasources/product_snapshot_local_datasource.dart';
import '../../domain/entities/product_entity.dart';
import 'product_provider.dart';

final productSnapshotDatasourceProvider =
    Provider<ProductSnapshotLocalDatasource>((ref) {
      return ProductSnapshotLocalDatasource(ref.watch(appDatabaseProvider));
    });

/// Compares the live [ProductEntity] against any saved favorite snapshot for
/// its barcode. Returns null when no snapshot exists or no meaningful change
/// occurred.
final productChangeAlertProvider =
    FutureProvider.family<IngredientChangeReport?, ProductEntity>((
      ref,
      product,
    ) async {
      final ds = ref.watch(productSnapshotDatasourceProvider);
      final baseline = await ds.getByBarcode(product.barcode);
      if (baseline == null) return null;

      final current = ProductSnapshotData(
        barcode: product.barcode,
        takenAt: DateTime.now().toUtc(),
        ingredientsText: product.ingredientsText,
        sugars: product.nutriments.sugars,
        salt: product.nutriments.salt,
        saturatedFat: product.nutriments.saturatedFat,
        additivesTags: product.additivesTags,
        allergensTags: product.allergensTags,
      );
      return IngredientChangeDetector.detect(
        baseline: baseline,
        current: current,
      );
    });
