import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/locale_provider.dart';
import '../../../../core/services/calorie_target_calculator.dart';
import '../../../../core/services/health_safety_store.dart';
import '../../../../core/services/nutrient_targets.dart';
import '../../../../core/session/app_session.dart';
import '../../../product/presentation/providers/product_provider.dart';
import '../../data/adaptive_calorie_store.dart';
import '../../data/datasources/user_metrics_local_datasource.dart';
import '../../data/datasources/user_metrics_remote_datasource.dart';
import '../../domain/entities/user_metrics_entity.dart';

final adaptiveCalorieStoreProvider = Provider<AdaptiveCalorieStore?>((ref) {
  try {
    return AdaptiveCalorieStore(ref.watch(sharedPreferencesProvider));
  } catch (_) {
    return null;
  }
});

final adaptedCalorieTargetProvider = Provider<int?>((ref) {
  return ref.watch(adaptiveCalorieStoreProvider)?.adaptedTargetKcal;
});

final userMetricsLocalDataSourceProvider = Provider<UserMetricsLocalDataSource>(
  (ref) => UserMetricsLocalDataSourceImpl(ref.watch(appDatabaseProvider)),
);

// --- Signed-in cloud mirror ---
// Write-only from this task's scope: the wizard's finish handler upserts
// here for authenticated users right after the local save. No pull/merge
// path exists yet — local Drift remains the single source of truth read by
// every screen (see userMetricsProvider below).
final userMetricsRemoteDataSourceProvider =
    Provider<UserMetricsRemoteDataSource>(
      (ref) => UserMetricsRemoteDataSource(ref.watch(supabaseClientProvider)),
    );

/// `effectiveUserIdProvider` yalnızca çıkış yapılmış kullanıcıda null döner
/// (router zaten /login'e yönlendirmiş olur) — o durumda metrics de yok.
final userMetricsProvider = FutureProvider<UserMetricsEntity?>((ref) async {
  final userId = ref.watch(effectiveUserIdProvider);
  if (userId == null) return null;
  return ref.watch(userMetricsLocalDataSourceProvider).get(userId);
});

/// Kalori açığı ve aralıklı oruç önerilmemesi gereken kullanıcı mı?
/// Hedefi hesaplayan ve orucu başlatan her yol bunu okur.
final healthRestrictedProvider = Provider<bool>((ref) {
  final metrics = ref.watch(userMetricsProvider).value;
  return isHealthRestricted(
    hasCondition: ref.watch(healthSafetyProvider),
    age: metrics?.ageAt(DateTime.now()),
  );
});

/// Günlük kalori hedefi. Metrics girilmemişse besin etiketlerinin klasik
/// 2000 kcal varsayımına düşer — hiçbir ekran metrics'in varlığına bağımlı
/// olmamalı. Uyarlanmış hedef kayıtlıysa ve güvenli tabanın (max(BMR, 1200))
/// üzerindeyse o kullanılır.
final dailyCalorieTargetProvider = Provider<int>((ref) {
  final metrics = ref.watch(userMetricsProvider).value;
  if (metrics == null) return kDefaultDailyCalories;
  final restricted = ref.watch(healthRestrictedProvider);
  final calc = calculateCalorieTarget(
    metrics.toCalculatorInput(DateTime.now(), deficitAllowed: !restricted),
  );
  // Uyarlanmış hedef, cevaptan önce bir açıkla hesaplanmış olabilir.
  if (restricted) return calc.target;
  final adapted = ref.watch(adaptedCalorieTargetProvider);
  final safeFloor = math.max(calc.bmr, 1200);
  if (adapted != null && adapted >= safeFloor) {
    return adapted;
  }
  return calc.target;
});

/// Günlük protein hedefi (g); sağlık kısıtı varsa null.
final dailyProteinTargetProvider = Provider<int?>((ref) {
  return proteinTargetGrams(
    weightKg: ref.watch(userMetricsProvider).value?.weightKg,
    restricted: ref.watch(healthRestrictedProvider),
  );
});

/// Kişisel hedef VARSA değeri, yoksa null. Dipnotun/yüzdeliklerin hangi metni
/// seçeceğini belirler: `dailyCalorieTargetProvider` metrics olsun olmasın
/// her zaman bir sayı döndürür, bu yüzden "metrics yok" ile "hedef tesadüfen
/// 2000 kcal çıktı" ayrımı buradan yapılır — çağıran ekranlar bu ayrımı
/// kendileri tekrar tekrar kurmasın diye tek yerde toplanmıştır.
final personalDailyCaloriesProvider = Provider<int?>((ref) {
  final metrics = ref.watch(userMetricsProvider).value;
  if (metrics == null) return null;
  return ref.watch(dailyCalorieTargetProvider);
});
