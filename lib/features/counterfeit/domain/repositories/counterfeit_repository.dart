import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failures.dart';
import '../entities/counterfeit_entity.dart';

abstract interface class CounterfeitRepository {
  /// Checks if a product matches any counterfeit record.
  /// Matches by barcode (exact) or brand name (whole words, case-insensitive).
  /// Returns [null] when no match is found.
  Future<Either<Failure, CounterfeitEntity?>> checkProduct({
    required String barcode,
    String? brand,
  });

  /// Refreshes the cached list when it is older than the sync threshold.
  Future<void> syncIfStale();

  /// Fetches all counterfeit records from Supabase and caches locally.
  Future<Either<Failure, void>> syncFromSupabase();
}
