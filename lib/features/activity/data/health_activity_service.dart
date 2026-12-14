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
      final has = await _health.hasPermissions(
        _types,
        permissions: _permissions,
      );
      if (has != true) return null;

      final midnight = DateTime(now.year, now.month, now.day);
      final steps = await _health.getTotalStepsInInterval(midnight, now) ?? 0;

      final energyPoints = await _health.getHealthDataFromTypes(
        types: const [HealthDataType.ACTIVE_ENERGY_BURNED],
        startTime: midnight,
        endTime: now,
      );
      final uniquePoints = _health.removeDuplicates(energyPoints);
      var activeKcal = 0.0;
      for (final point in uniquePoints) {
        final value = point.value;
        if (value is NumericHealthValue) {
          activeKcal += value.numericValue.toDouble();
        }
      }

      return DailyActivity(
        steps: steps < 0 ? 0 : steps,
        activeCaloriesKcal: activeKcal < 0 ? 0 : activeKcal.round(),
        fetchedAt: now,
      );
    } catch (e) {
      debugPrint('[HealthActivity] readTodayActivity failed: $e');
      return null;
    }
  }
}
