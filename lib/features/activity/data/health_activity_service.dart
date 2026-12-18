import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:health/health.dart';

import '../domain/daily_activity.dart';

abstract interface class HealthActivityService {
  Future<bool> requestReadAuthorization();
  Future<DailyActivity?> readTodayActivity(DateTime now);
}

/// Salt-okuma Health Connect (Android) / Apple HealthKit (iOS) istemcisi.
///
/// Veri yalnızca cihazda gösterilir; hiçbir sunucuya veya analitiğe yazılmaz.
class DeviceHealthActivityService implements HealthActivityService {
  final Health _health;
  bool _configured = false;

  DeviceHealthActivityService({Health? health}) : _health = health ?? Health();

  static const _types = <HealthDataType>[
    HealthDataType.STEPS,
    HealthDataType.ACTIVE_ENERGY_BURNED,
  ];
  static const _permissions = <HealthDataAccess>[
    HealthDataAccess.READ,
    HealthDataAccess.READ,
  ];

  Future<void> _ensureConfigured() async {
    if (_configured) return;
    await _health.configure();
    _configured = true;
  }

  @override
  Future<bool> requestReadAuthorization() async {
    try {
      await _ensureConfigured();
      final has = await _health.hasPermissions(
        _types,
        permissions: _permissions,
      );
      if (has == true) return true;
      return await _health.requestAuthorization(
        _types,
        permissions: _permissions,
      );
    } catch (e) {
      debugPrint('[HealthActivity] authorization failed: $e');
      return false;
    }
  }

  @override
  Future<DailyActivity?> readTodayActivity(DateTime now) async {
    try {
      await _ensureConfigured();
      final midnight = DateTime(now.year, now.month, now.day);
      // Android'de kullanıcı izinlerden yalnızca birini verebilir; her tür
      // ayrı okunur.
      final steps = await _canRead(HealthDataType.STEPS)
          ? await _health.getTotalStepsInInterval(midnight, now)
          : null;
      final activeKcal = await _canRead(HealthDataType.ACTIVE_ENERGY_BURNED)
          ? await _readActiveKcal(midnight, now)
          : null;
      if (steps == null && activeKcal == null) return null;

      return DailyActivity(
        steps: steps == null ? null : math.max(steps, 0),
        activeCaloriesKcal: activeKcal == null
            ? null
            : math.max(activeKcal.round(), 0),
        fetchedAt: now,
      );
    } catch (e) {
      debugPrint('[HealthActivity] readTodayActivity failed: $e');
      return null;
    }
  }

  /// HealthKit okuma iznini gizlilik gereği açıklamaz ve iOS'ta burası hep
  /// null döner; yalnızca kesin `false` ret sayılır.
  Future<bool> _canRead(HealthDataType type) async =>
      await _health.hasPermissions([type]) != false;

  Future<double> _readActiveKcal(DateTime from, DateTime to) async {
    final points = await _health.getHealthDataFromTypes(
      types: const [HealthDataType.ACTIVE_ENERGY_BURNED],
      startTime: from,
      endTime: to,
    );
    var total = 0.0;
    for (final point in _health.removeDuplicates(points)) {
      final value = point.value;
      if (value is NumericHealthValue) total += value.numericValue.toDouble();
    }
    return total;
  }
}
