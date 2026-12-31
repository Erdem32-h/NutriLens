import 'package:drift/drift.dart';

import '../../../../config/drift/app_database.dart';
import '../../../../core/constants/score_constants.dart';
import '../../../../core/error/exceptions.dart';
import '../models/counterfeit_dto.dart';
import '../../domain/entities/counterfeit_entity.dart';

abstract interface class CounterfeitLocalDataSource {
  /// Checks by barcode (exact) first, then by brand and product name together.
  Future<CounterfeitEntity?> findMatch({
    required String barcode,
    String? brand,
    String? productName,
  });

  /// Replaces all cached records with [records].
  Future<void> replaceAll(List<CounterfeitEntity> records);

  /// Returns the timestamp of the most recent sync, or null if never synced.
  Future<DateTime?> lastSyncedAt();
}

final class CounterfeitLocalDataSourceImpl
    implements CounterfeitLocalDataSource {
  final AppDatabase _db;

  const CounterfeitLocalDataSourceImpl(this._db);

  @override
  Future<CounterfeitEntity?> findMatch({
    required String barcode,
    String? brand,
    String? productName,
  }) async {
    try {
      // 1. Exact barcode match
      // limit(1): one product can be listed more than once.
      final byBarcode =
          await (_db.select(_db.counterfeitProducts)
                ..where((t) => t.barcode.equals(barcode))
                ..limit(1))
              .getSingleOrNull();
      if (byBarcode != null) return CounterfeitDto.fromRow(byBarcode);

      // 2. Same brand AND same product. The official list names single
      // products, so the brand alone would accuse everything else it sells.
      // A product can carry several comma-separated brands.
      final brands = {for (final b in (brand ?? '').split(',')) _brandKey(b)}
        ..remove('');
      final nameWords = _words(productName ?? '').toSet();
      if (brands.isEmpty || nameWords.isEmpty) return null;
      for (final row in await _db.select(_db.counterfeitProducts).get()) {
        if (!brands.contains(_brandKey(row.brandName))) continue;
        final listedWords = _words(row.productName);
        if (listedWords.isNotEmpty && nameWords.containsAll(listedWords)) {
          return CounterfeitDto.fromRow(row);
        }
      }
      return null;
    } catch (e) {
      throw CacheException('Failed to query counterfeit DB: $e');
    }
  }

  static final _nonWord = RegExp(r'[^\p{L}\p{N}]+', unicode: true);

  /// Company-form words that a brand may or may not be written with.
  static const _companyWords = {
    'gida', 'sanayi', 'san', 've', 'ticaret', 'tic', 'limited', 'ltd', //
    'sirketi', 'sti', 'anonim', 'as', 'a', 's',
  };

  static List<String> _words(String raw) => ScoreConstants.normalizeTurkish(
    raw,
  ).split(_nonWord).where((w) => w.isNotEmpty).toList();

  /// Normalized brand without trailing company-form words; '' when empty.
  static String _brandKey(String raw) {
    final words = _words(raw);
    while (words.length > 1 && _companyWords.contains(words.last)) {
      words.removeLast();
    }
    return words.join(' ');
  }

  @override
  Future<void> replaceAll(List<CounterfeitEntity> records) async {
    try {
      await _db.transaction(() async {
        await _db.delete(_db.counterfeitProducts).go();
        for (final entity in records) {
          await _db
              .into(_db.counterfeitProducts)
              .insertOnConflictUpdate(
                CounterfeitProductsCompanion.insert(
                  id: entity.id,
                  brandName: entity.brandName,
                  productName: entity.productName,
                  category: Value(entity.category),
                  violationType: entity.violationType,
                  violationDetail: Value(entity.violationDetail),
                  province: Value(entity.province),
                  detectionDate: Value(entity.detectionDate),
                  barcode: Value(entity.barcode),
                  sourceUrl: Value(entity.sourceUrl),
                ),
              );
        }
      });
    } catch (e) {
      throw CacheException('Failed to replace counterfeit records: $e');
    }
  }

  @override
  Future<DateTime?> lastSyncedAt() async {
    try {
      final row =
          await (_db.select(_db.counterfeitProducts)
                ..orderBy([(t) => OrderingTerm.desc(t.syncedAt)])
                ..limit(1))
              .getSingleOrNull();
      return row?.syncedAt;
    } catch (_) {
      return null;
    }
  }
}
