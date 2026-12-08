import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

import '../../config/drift/app_database.dart';
import '../constants/macro_reference_constants.dart';
import '../../features/product/data/models/nutriments_dto.dart';
import '../../features/product/domain/entities/nutriments_entity.dart';
import '../../features/water/domain/water_day.dart';
import '../../features/water/domain/water_goal.dart';

/// Pushes today's meal summary to the OS-level home-screen widget on
/// both Android (AppWidget) and iOS (WidgetKit).
///
/// The widget design is a single "today snapshot + Tara button" card:
///   • Big number   → kcal eaten today
///   • Subtitle     → "N öğün" (count of meals captured today)
///   • CTA          → tap deep-links to `nutrilens://scanner`
///
/// Update triggers:
///   1. App startup (bootstrap) — initial population
///   2. After a meal is saved or deleted
///   3. After a barcode scan is added to history (so user feels the
///      app is "live" even before reopening it)
///   4. OS scheduler — Android refresh interval is configured in the
///      provider XML (every ~2h); iOS uses timeline policy.
class HomeWidgetService {
  /// Every Android widget style (A classic, B ring, C light, E strip). Must
  /// match the receiver class names in AndroidManifest.xml — a data change
  /// redraws all of them.
  @visibleForTesting
  static const androidProviderNames = [
    'NutriLensHomeWidgetProvider',
    'NutriLensRingWidgetProvider',
    'NutriLensLightWidgetProvider',
    'NutriLensStripWidgetProvider',
  ];
  // iOS App Group + widget kind. Keep in sync with Swift code.
  static const String _appGroupId = 'group.app.nutrilens.ios';
  static const String _iosWidgetName = 'NutriLensHomeWidget';

  // Keys written to shared storage; native code reads the same keys.
  static const _keyKcal = 'today_kcal';
  static const _keyKcalTarget = 'today_kcal_target';
  static const _keyMealCount = 'today_meal_count';
  // Local time. Native widgets read its date part as the day the meal numbers
  // belong to and show 0 on any other day. Only [refresh] may write it: a
  // native "+1 Su" moves the water day forward without touching meals.
  static const _keyLastUpdate = 'last_update_iso';
  static const _keyProteinPct = 'today_protein_pct';
  static const _keyCarbPct = 'today_carb_pct';
  static const _keyFatPct = 'today_fat_pct';
  static const _keyWaterGlasses = 'today_water_glasses';
  static const _keyWaterGoal = 'today_water_goal';
  static const _keyWaterDay = 'today_water_day';
  static const _keyPendingWaterQueue = 'pending_water_queue';

  /// Parses `"yyyy-MM-dd:count,..."` written by native background widget taps.
  @visibleForTesting
  static Map<String, int> parsePendingWaterQueue(String? raw) {
    if (raw == null || raw.trim().isEmpty) return const {};
    final out = <String, int>{};
    for (final entry in raw.split(',')) {
      final parts = entry.trim().split(':');
      if (parts.length != 2) continue;
      final day = parts[0].trim();
      final count = int.tryParse(parts[1].trim());
      if (day.isEmpty || count == null || count <= 0) continue;
      out[day] = (out[day] ?? 0) + count;
    }
    return out;
  }

  /// Serializes a day → count map back to `"yyyy-MM-dd:count,..."`.
  @visibleForTesting
  static String encodePendingWaterQueue(Map<String, int> queue) {
    final entries = queue.entries.where((e) => e.value > 0).toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    return entries.map((e) => '${e.key}:${e.value}').join(',');
  }

  /// Reads and atomically clears any `+1 Su` taps queued natively from the
  /// home-screen widget while the app was closed or backgrounded.
  static Future<Map<String, int>> consumePendingWaterQueue() async {
    try {
      final raw = await HomeWidget.getWidgetData<String>(_keyPendingWaterQueue);
      final parsed = parsePendingWaterQueue(raw);
      if (parsed.isEmpty) return const {};
      await HomeWidget.saveWidgetData<String>(_keyPendingWaterQueue, '');
      return parsed;
    } catch (e) {
      debugPrint('[HomeWidget] consumePendingWaterQueue failed: $e');
      return const {};
    }
  }

  final AppDatabase _db;

  const HomeWidgetService(this._db);

  /// One-time bootstrap. The app group MUST be set before the first
  /// `saveWidgetData` call or iOS writes go to the default sandbox and
  /// the widget never sees them.
  static Future<void> initialize() async {
    try {
      await HomeWidget.setAppGroupId(_appGroupId);
    } catch (e) {
      // Older OS / not-installed widget — non-fatal.
      debugPrint('[HomeWidget] setAppGroupId failed: $e');
    }
  }

  /// Bugünün makro-kcal paylarını (0-100 int) hesaplar. Payda üç
  /// makronun toplam kcal'idir; veri yoksa üçü de 0 döner.
  @visibleForTesting
  static ({int protein, int carb, int fat}) macroPercentages(
    Iterable<NutrimentsEntity> items,
  ) {
    var proteinKcal = 0.0, carbKcal = 0.0, fatKcal = 0.0;
    for (final n in items) {
      proteinKcal +=
          (n.proteins ?? 0) * MacroReferenceConstants.kcalPerGramProtein;
      carbKcal +=
          (n.carbohydrates ?? 0) * MacroReferenceConstants.kcalPerGramCarb;
      fatKcal += (n.fat ?? 0) * MacroReferenceConstants.kcalPerGramFat;
    }
    final total = proteinKcal + carbKcal + fatKcal;
    if (total == 0) return (protein: 0, carb: 0, fat: 0);
    return (
      protein: (proteinKcal / total * 100).round(),
      carb: (carbKcal / total * 100).round(),
      fat: (fatKcal / total * 100).round(),
    );
  }

  /// Stores the user's daily calorie target for the ring styles (B, E) and
  /// redraws. Called whenever `dailyCalorieTargetProvider` changes.
  static Future<void> saveCalorieTarget(int kcal) async {
    if (kcal <= 0) return;
    try {
      await HomeWidget.saveWidgetData<int>(_keyKcalTarget, kcal);
      await _updateAllWidgets();
    } catch (e) {
      debugPrint('[HomeWidget] saveCalorieTarget failed: $e');
    }
  }

  static Future<void> _updateAllWidgets() async {
    if (defaultTargetPlatform != TargetPlatform.android) {
      await HomeWidget.updateWidget(iOSName: _iosWidgetName);
      return;
    }
    for (final name in androidProviderNames) {
      await HomeWidget.updateWidget(androidName: name);
    }
  }

  /// Recompute today's snapshot from Drift and push it to the widget.
  /// Safe to call from anywhere; failures are logged and swallowed —
  /// the widget is a nice-to-have, never break the host app for it.
  Future<void> refresh({String? userId}) async {
    try {
      final now = DateTime.now();
      final dayStart = DateTime(now.year, now.month, now.day);
      final dayEnd = dayStart.add(const Duration(days: 1));

      // Sum kcal across all meals captured today. If a userId is
      // available we scope to that user; otherwise we sum across the
      // whole local table (fresh install / signed-out edge cases just
      // produce a 0 — no privacy leak because Drift is per-device).
      final query = _db.select(_db.mealEntries)
        ..where(
          (t) =>
              t.capturedAt.isBiggerOrEqualValue(dayStart) &
              t.capturedAt.isSmallerThanValue(dayEnd),
        );
      if (userId != null) {
        query.where((t) => t.userId.equals(userId));
      }
      final rows = await query.get();

      var kcal = 0.0;
      for (final r in rows) {
        kcal += r.calories;
      }
      final count = rows.length;

      final macros = macroPercentages(
        rows.map((r) => NutrimentsDto.fromJsonString(r.nutriments)),
      );

      final todayKey = waterDayKey(now);
      final waterQuery = _db.select(_db.waterLogs)
        ..where((t) => t.day.equals(todayKey));
      if (userId != null) {
        waterQuery.where((t) => t.userId.equals(userId));
      }
      final waterRows = await waterQuery.get();
      var waterGlasses = 0;
      var waterGoal = kDefaultWaterGoalGlasses;
      for (final w in waterRows) {
        waterGlasses += w.glasses;
        if (w.goalGlasses > 0) waterGoal = w.goalGlasses;
      }

      // Preserve unsynced native widget taps for today so an early refresh
      // (e.g. during bootstrap) never overwrites the user's optimistic count.
      try {
        final rawPending = await HomeWidget.getWidgetData<String>(
          _keyPendingWaterQueue,
        );
        final pendingToday = parsePendingWaterQueue(rawPending)[todayKey] ?? 0;
        waterGlasses += pendingToday;
      } catch (_) {}

      await Future.wait<void>([
        HomeWidget.saveWidgetData<int>(_keyKcal, kcal.round()),
        HomeWidget.saveWidgetData<int>(_keyMealCount, count),
        HomeWidget.saveWidgetData<String>(
          _keyLastUpdate,
          now.toIso8601String(),
        ),
        HomeWidget.saveWidgetData<int>(_keyProteinPct, macros.protein),
        HomeWidget.saveWidgetData<int>(_keyCarbPct, macros.carb),
        HomeWidget.saveWidgetData<int>(_keyFatPct, macros.fat),
        HomeWidget.saveWidgetData<int>(_keyWaterGlasses, waterGlasses),
        HomeWidget.saveWidgetData<int>(_keyWaterGoal, waterGoal),
        HomeWidget.saveWidgetData<String>(_keyWaterDay, todayKey),
      ]);

      await _updateAllWidgets();

      debugPrint(
        '[HomeWidget] refreshed → ${kcal.round()} kcal · $count öğün · '
        '$waterGlasses/$waterGoal su',
      );
    } catch (e) {
      debugPrint('[HomeWidget] refresh failed: $e');
    }
  }
}
