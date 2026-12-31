import 'package:fpdart/fpdart.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/counterfeit_entity.dart';
import '../../domain/repositories/counterfeit_repository.dart';
import '../datasources/counterfeit_local_datasource.dart';
import '../models/counterfeit_dto.dart';

class CounterfeitRepositoryImpl implements CounterfeitRepository {
  final CounterfeitLocalDataSource _local;
  final SupabaseClient _supabase;

  /// Re-sync if cached data is older than this threshold.
  static const _syncThreshold = Duration(days: 7);

  static const _pageSize = 1000;

  const CounterfeitRepositoryImpl({
    required CounterfeitLocalDataSource local,
    required SupabaseClient supabase,
  }) : _local = local,
       _supabase = supabase;

  @override
  Future<Either<Failure, CounterfeitEntity?>> checkProduct({
    required String barcode,
    String? brand,
    String? productName,
  }) async {
    try {
      await syncIfStale();

      final result = await _local.findMatch(
        barcode: barcode,
        brand: brand,
        productName: productName,
      );
      return Right(result);
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<void> syncIfStale() async {
    final lastSync = await _local.lastSyncedAt();
    if (lastSync == null ||
        DateTime.now().difference(lastSync) > _syncThreshold) {
      await syncFromSupabase();
    }
  }

  @override
  Future<Either<Failure, void>> syncFromSupabase() async {
    try {
      // The API returns at most 1000 rows per request; the official list is
      // longer than that.
      final entities = <CounterfeitEntity>[];
      while (true) {
        final rows = await _supabase
            .from('counterfeit_products')
            .select()
            .order('id', ascending: true)
            .range(entities.length, entities.length + _pageSize - 1);
        entities.addAll(rows.map(CounterfeitDto.fromSupabase));
        if (rows.length < _pageSize) break;
      }

      await _local.replaceAll(entities);
      return const Right(null);
    } catch (e) {
      // Sync failure is non-critical; don't surface to UI
      return Left(ServerFailure('Counterfeit sync failed: $e'));
    }
  }
}
