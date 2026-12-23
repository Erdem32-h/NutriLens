import 'dart:math' as math;

import '../../../core/services/calorie_target_calculator.dart';
import '../../meals/domain/entities/meal_entry_entity.dart';
import '../../profile/domain/entities/user_metrics_entity.dart';
import 'weight_entry.dart';

class AdaptiveCalorieSuggestion {
  final int currentTargetKcal;
  final int suggestedTargetKcal;
  final int deltaKcal;
  final int avgIntakeKcal;
  final double weeklyKgChange;

  const AdaptiveCalorieSuggestion({
    required this.currentTargetKcal,
    required this.suggestedTargetKcal,
    required this.deltaKcal,
    required this.avgIntakeKcal,
    required this.weeklyKgChange,
  });
}

/// 1 kg vücut ağırlığı değişimi ≈ 7700 kcal.
const double _kcalPerKg = 7700.0;
const int _minWeightPoints = 4;
const int _minWeightSpanDays = 14;
const int _weightLookbackDays = 28;
const int _mealLookbackDays = 14;
const int _minMealDays = 10;
const double _minValidDailyKcal = 400.0;
const int _maxStepDeltaKcal = 200;
const int _minMeaningfulDeltaKcal = 50;
const int _absoluteFloorKcal = 1200;
const int _absoluteCeilingKcal = 4500;

/// Gerçek kilo gidişatı + kaydedilen öğün kalorilerine göre uyarlanmış günlük
/// kalori hedefi önerisi hesaplar. Yetersiz veri, hedef kiloyu koruma dışı
/// eksik BKİ veya küçük fark (<50 kcal) durumunda `null` döner.
AdaptiveCalorieSuggestion? computeAdaptiveCalorieSuggestion({
  required UserMetricsEntity metrics,
  required int currentTargetKcal,
  required List<WeightEntry> weightEntries,
  required List<MealEntryEntity> recentMeals,
  required DateTime now,
  bool healthRestricted = false,
}) {
  if (healthRestricted) return null;
  final targetKg = metrics.targetWeightKg;
  if (targetKg == null) return null;

  // Sağlıklı aralığın altındaki hedefler için açık/uyarlama önerme.
  if (isBelowHealthyRange(heightCm: metrics.heightCm, weightKg: targetKg)) {
    return null;
  }

  final todayStart = DateTime(now.year, now.month, now.day);
  final weightCutoff = todayStart.subtract(
    const Duration(days: _weightLookbackDays),
  );

  final inWindowWeights = <({DateTime date, double kg})>[];
  for (final e in weightEntries) {
    final parsed = DateTime.tryParse(e.day);
    if (parsed == null) continue;
    final dayDate = DateTime(parsed.year, parsed.month, parsed.day);
    if (!dayDate.isBefore(weightCutoff) && !dayDate.isAfter(todayStart)) {
      inWindowWeights.add((date: dayDate, kg: e.weightKg));
    }
  }
  inWindowWeights.sort((a, b) => a.date.compareTo(b.date));

  if (inWindowWeights.length < _minWeightPoints) return null;
  // Saate yuvarla: yaz saati geçişinde 14 gün, 13 gün 23 saat sürer.
  final spanDays =
      (inWindowWeights.last.date
                  .difference(inWindowWeights.first.date)
                  .inHours /
              24)
          .round();
  if (spanDays < _minWeightSpanDays) return null;

  final mealCutoff = todayStart.subtract(
    const Duration(days: _mealLookbackDays - 1),
  );
  final dailyTotals = <String, double>{};
  for (final m in recentMeals) {
    final d = DateTime(m.capturedAt.year, m.capturedAt.month, m.capturedAt.day);
    // Bugün henüz bitmedi; yarım gün ortalamayı (ve hedefi) aşağı çeker.
    if (d.isBefore(mealCutoff) || !d.isBefore(todayStart)) continue;
    final key = '${d.year}-${d.month}-${d.day}';
    dailyTotals[key] = (dailyTotals[key] ?? 0) + m.calories;
  }

  final validDays = dailyTotals.values
      .where((kcal) => kcal >= _minValidDailyKcal)
      .toList(growable: false);
  if (validDays.length < _minMealDays) return null;

  final avgIntake =
      validDays.fold<double>(0, (sum, v) => sum + v) / validDays.length;
  final weeks = spanDays / 7.0;
  final weeklyKgChange =
      (inWindowWeights.last.kg - inWindowWeights.first.kg) / weeks;

  // Gözlenen enerji dengesi → gerçekçi TDEE tahmini:
  // kilo değişimi pozitifse alım > harcama demektir.
  final impliedTdee = avgIntake - (weeklyKgChange * _kcalPerKg / 7.0);

  final currentKg = inWindowWeights.last.kg;
  final double desiredOffset;
  if (targetKg < currentKg - 1) {
    desiredOffset = -400.0; // haftalık ~0.36 kg kayıp hedefi
  } else if (targetKg > currentKg + 1) {
    desiredOffset = 250.0;
  } else {
    desiredOffset = 0.0;
  }

  final rawSuggested = impliedTdee + desiredOffset;
  final clampedDelta = (rawSuggested - currentTargetKcal).clamp(
    -_maxStepDeltaKcal.toDouble(),
    _maxStepDeltaKcal.toDouble(),
  );

  final baseCalc = calculateCalorieTarget(metrics.toCalculatorInput(now));
  final floor = math.max(baseCalc.bmr, _absoluteFloorKcal).toDouble();
  final bounded = (currentTargetKcal + clampedDelta).clamp(
    floor,
    _absoluteCeilingKcal.toDouble(),
  );
  final suggested = (bounded / 10).round() * 10;
  final delta = suggested - currentTargetKcal;

  if (delta.abs() < _minMeaningfulDeltaKcal) return null;

  return AdaptiveCalorieSuggestion(
    currentTargetKcal: currentTargetKcal,
    suggestedTargetKcal: suggested,
    deltaKcal: delta,
    avgIntakeKcal: avgIntake.round(),
    weeklyKgChange: weeklyKgChange,
  );
}
