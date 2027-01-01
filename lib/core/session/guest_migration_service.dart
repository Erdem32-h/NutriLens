import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/breathing/data/breathing_local_datasource.dart';
import '../../features/breathing/presentation/providers/breathing_provider.dart';
import '../../features/fasting/data/fasting_sessions_local_datasource.dart';
import '../../features/fasting/presentation/providers/fasting_provider.dart';
import '../../features/history/data/datasources/scan_history_local_datasource.dart';
import '../../features/history/presentation/providers/history_provider.dart';
import '../../features/meals/data/datasources/meal_local_datasource.dart';
import '../../features/meals/presentation/providers/meal_provider.dart';
import '../../features/profile/data/datasources/user_metrics_local_datasource.dart';
import '../../features/profile/presentation/providers/user_metrics_provider.dart';
import '../../features/ramadan/data/fasting_days_local_datasource.dart';
import '../../features/ramadan/presentation/providers/ramadan_provider.dart';
import '../../features/water/data/datasources/water_local_datasource.dart';
import '../../features/water/presentation/providers/water_provider.dart';
import '../../features/weight/data/weight_local_datasource.dart';
import '../../features/weight/presentation/providers/weight_provider.dart';
import '../services/guest_scan_counter.dart';
import 'app_session.dart';

/// Snapshot of what would be moved during a guest→register migration.
/// Shown to the user in the post-register prompt so they can decide
/// whether to upload their on-device data to their fresh account.
class GuestDataSummary {
  final int scanCount;
  final int mealCount;

  /// Guest'in ölçü sihirbazını tamamlayıp tamamlamadığı. Tarama/öğün
  /// sayısına dahil değil çünkü ayrı bir Drift tablosundan (`user_metrics`)
  /// geliyor — ama `isEmpty`e dahil edilmezse "taşınacak/silinecek bir şey
  /// yok" yanlış sonucuna varılır: hem yeni hesap sessizce 2000 kcal
  /// varsayılanına düşer hem de misafir satırı silinmeyip cihazdaki bir
  /// sonraki misafire sızar (sağlık verisi sızıntısı — bkz. discard()).
  final bool hasMetrics;

  /// Days with a water log. Local-only data, but still the guest's — counts
  /// toward "is there anything to move", same reasoning as [hasMetrics].
  final int waterDayCount;

  /// Days with a breathing set. Local-only data, same reasoning as
  /// [waterDayCount].
  final int breathingDayCount;

  /// Days marked as fasted (Ramadan). Local-only data, same reasoning as
  /// [waterDayCount].
  final int fastingDayCount;

  /// Completed intermittent-fasting sessions. Local-only data, same
  /// reasoning as [waterDayCount].
  final int completedFastCount;

  /// A fast currently running. Not counted by [completedFastCount] (that's
  /// ended fasts only) but still has to gate [isEmpty] — otherwise a guest
  /// whose only data is an in-progress fast reads as "nothing to move",
  /// `migrate`/`discard` never run, and the running row leaks to the next
  /// guest session on the device (same class of bug [hasMetrics] guards
  /// against).
  final bool hasActiveFast;

  const GuestDataSummary({
    required this.scanCount,
    required this.mealCount,
    required this.hasMetrics,
    this.waterDayCount = 0,
    this.breathingDayCount = 0,
    this.fastingDayCount = 0,
    this.completedFastCount = 0,
    this.hasActiveFast = false,
  });

  bool get isEmpty =>
      scanCount == 0 &&
      mealCount == 0 &&
      !hasMetrics &&
      waterDayCount == 0 &&
      breathingDayCount == 0 &&
      fastingDayCount == 0 &&
      completedFastCount == 0 &&
      !hasActiveFast;
}

class GuestMigrationService {
  final ScanHistoryLocalDataSource _scanDs;
  final MealLocalDataSource _mealDs;
  final UserMetricsLocalDataSource _metricsDs;
  final WaterLocalDataSource _waterDs;
  final WeightLocalDataSource _weightDs;
  final BreathingLocalDataSource _breathingDs;
  final FastingDaysLocalDataSource _fastingDs;
  final FastingSessionsLocalDataSource _fastingSessionsDs;
  final SupabaseClient _supabase;
  final GuestScanCounter _counter;

  GuestMigrationService({
    required ScanHistoryLocalDataSource scanDs,
    required MealLocalDataSource mealDs,
    required UserMetricsLocalDataSource metricsDs,
    required WaterLocalDataSource waterDs,
    required WeightLocalDataSource weightDs,
    required BreathingLocalDataSource breathingDs,
    required FastingDaysLocalDataSource fastingDs,
    required FastingSessionsLocalDataSource fastingSessionsDs,
    required SupabaseClient supabase,
    required GuestScanCounter counter,
  }) : _scanDs = scanDs,
       _mealDs = mealDs,
       _metricsDs = metricsDs,
       _waterDs = waterDs,
       _weightDs = weightDs,
       _breathingDs = breathingDs,
       _fastingDs = fastingDs,
       _fastingSessionsDs = fastingSessionsDs,
       _supabase = supabase,
       _counter = counter;

  Future<GuestDataSummary> inspectPending() async {
    final scans = await _scanDs.countByUser(kGuestUserId);
    final meals = await _mealDs.countByUser(kGuestUserId);
    final metrics = await _metricsDs.get(kGuestUserId);
    final waterDays = await _waterDs.countDays(kGuestUserId);
    final breathingDays = await _breathingDs.countDays(kGuestUserId);
    final fastingDays = await _fastingDs.countDays(kGuestUserId);
    final completedFasts = await _fastingSessionsDs.countCompleted(
      kGuestUserId,
    );
    final activeFast = await _fastingSessionsDs.active(kGuestUserId);
    return GuestDataSummary(
      scanCount: scans,
      mealCount: meals,
      hasMetrics: metrics != null,
      waterDayCount: waterDays,
      breathingDayCount: breathingDays,
      fastingDayCount: fastingDays,
      completedFastCount: completedFasts,
      hasActiveFast: activeFast != null,
    );
  }

  /// Performs the migration:
  ///   1. Re-key local Drift rows (scan_history, meal_entries,
  ///      user_metrics, water_logs, weight_entries, breathing_logs) from [kGuestUserId] to [newUserId] — instant,
  ///      all-or-nothing per table. `user_metrics` never overwrites an
  ///      existing row on the target account (see
  ///      [UserMetricsLocalDataSource.reassignOwner]).
  ///   2. Bulk-upsert scan rows into Supabase so the new user sees
  ///      their guest history on other devices. Meals stay local-only
  ///      (matches the current "meals are device-local" design).
  ///   3. Resets the guest scan counter so the new authenticated user
  ///      starts with their server-side daily limit, not the consumed
  ///      guest budget.
  ///
  /// On Supabase failure the local reassignment still stands — the
  /// data is at least visible inside the app, and a future read-path
  /// retry can re-upload. Throwing here would leave the user wondering
  /// where their stuff went.
  Future<void> migrate({required String newUserId}) async {
    // 1. Local re-key (must succeed; otherwise the data is invisible)
    await _scanDs.reassignOwner(fromUserId: kGuestUserId, toUserId: newUserId);
    await _mealDs.reassignOwner(fromUserId: kGuestUserId, toUserId: newUserId);
    await _metricsDs.reassignOwner(
      fromUserId: kGuestUserId,
      toUserId: newUserId,
    );
    await _waterDs.reassignOwner(fromUserId: kGuestUserId, toUserId: newUserId);
    await _weightDs.reassignOwner(
      fromUserId: kGuestUserId,
      toUserId: newUserId,
    );
    await _breathingDs.reassignOwner(
      fromUserId: kGuestUserId,
      toUserId: newUserId,
    );
    await _fastingDs.reassignOwner(
      fromUserId: kGuestUserId,
      toUserId: newUserId,
    );
    await _fastingSessionsDs.reassignOwner(
      fromUserId: kGuestUserId,
      toUserId: newUserId,
    );

    // 2. Cloud upload (best-effort — local data is already saved)
    try {
      final scans = await _scanDs.rawByUser(newUserId);
      if (scans.isNotEmpty) {
        final payload = scans
            .map(
              (m) => {
                'user_id': newUserId,
                'barcode': m['barcode'],
                'scanned_at': m['scanned_at'],
                'hp_score_at_scan': m['hp_score_at_scan'],
              },
            )
            .toList();
        await _supabase
            .from('scan_history')
            .upsert(payload, onConflict: 'user_id,barcode');
      }
    } catch (_) {
      // Non-fatal. Data is local; will sync on next read-write.
    }

    // 3. Reset guest counter so the new user gets fresh daily quota
    await _counter.reset();
  }

  /// Used when the user declines migration. Drops the guest-owned
  /// rows so they don't linger as orphaned data. We deliberately do
  /// NOT also touch the user's preferences (theme, locale, allergens)
  /// since those live in SharedPreferences and aren't tied to userId.
  Future<void> discard() async {
    final db = (_scanDs as ScanHistoryLocalDataSourceImpl);
    await db.clearHistory(kGuestUserId);
    // For meals we don't have a clearAll helper; reassign-to-discard
    // would leave stale rows. Easiest: read ids and delete them.
    final mealsToWipe = await _mealDs.getMeals(userId: kGuestUserId);
    for (final m in mealsToWipe) {
      await _mealDs.deleteMeal(m.id);
    }
    await _metricsDs.deleteFor(kGuestUserId);
    await _waterDs.deleteFor(kGuestUserId);
    await _weightDs.deleteFor(kGuestUserId);
    await _breathingDs.deleteFor(kGuestUserId);
    await _fastingDs.deleteFor(kGuestUserId);
    await _fastingSessionsDs.deleteFor(kGuestUserId);
    await _counter.reset();
  }
}

final guestMigrationServiceProvider = Provider<GuestMigrationService>((ref) {
  return GuestMigrationService(
    scanDs: ref.watch(scanHistoryLocalDataSourceProvider),
    mealDs: ref.watch(mealLocalDataSourceProvider),
    metricsDs: ref.watch(userMetricsLocalDataSourceProvider),
    waterDs: ref.watch(waterLocalDataSourceProvider),
    weightDs: ref.watch(weightLocalDataSourceProvider),
    breathingDs: ref.watch(breathingLocalDataSourceProvider),
    fastingDs: ref.watch(fastingDaysLocalDataSourceProvider),
    fastingSessionsDs: ref.watch(fastingSessionsLocalDataSourceProvider),
    supabase: Supabase.instance.client,
    counter: ref.watch(guestScanCounterProvider.notifier),
  );
});
