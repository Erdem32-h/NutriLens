import 'package:shared_preferences/shared_preferences.dart';

import '../../../history/data/datasources/scan_history_local_datasource.dart';
import '../../domain/entities/counterfeit_entity.dart';
import '../datasources/counterfeit_local_datasource.dart';

class PastScanCounterfeitMatch {
  final String barcode;
  final String? productName;
  final CounterfeitEntity counterfeit;

  const PastScanCounterfeitMatch({
    required this.barcode,
    required this.productName,
    required this.counterfeit,
  });

  String get alertKey => '$barcode::${counterfeit.id}';
}

class PastScanCounterfeitResult {
  final List<PastScanCounterfeitMatch> activeMatches;
  final List<PastScanCounterfeitMatch> newMatches;

  const PastScanCounterfeitResult({
    required this.activeMatches,
    required this.newMatches,
  });
}

/// Kullanıcının geçmiş taramalarını güncel Tarım Bakanlığı listesiyle karşılaştırır.
class PastScanCounterfeitChecker {
  static const dismissedAlertsKey = 'dismissed_counterfeit_alerts';
  static const notifiedAlertsKey = 'notified_counterfeit_alerts';
  static const keys = <String>[dismissedAlertsKey, notifiedAlertsKey];

  final ScanHistoryLocalDataSource _history;
  final CounterfeitLocalDataSource _counterfeit;
  final SharedPreferences _prefs;

  const PastScanCounterfeitChecker({
    required ScanHistoryLocalDataSource history,
    required CounterfeitLocalDataSource counterfeit,
    required SharedPreferences prefs,
  }) : _history = history,
       _counterfeit = counterfeit,
       _prefs = prefs;

  Future<PastScanCounterfeitResult> check({required String userId}) async {
    final scans = await _history.getHistory(userId: userId, limit: 50);
    if (scans.isEmpty) {
      return const PastScanCounterfeitResult(activeMatches: [], newMatches: []);
    }

    final dismissed = (_prefs.getStringList(dismissedAlertsKey) ?? const [])
        .toSet();
    final notified = (_prefs.getStringList(notifiedAlertsKey) ?? const [])
        .toSet();

    final active = <PastScanCounterfeitMatch>[];
    final newlyFound = <PastScanCounterfeitMatch>[];
    final seenBarcodes = <String>{};

    for (final scan in scans) {
      if (!seenBarcodes.add(scan.barcode)) continue;
      final match = await _counterfeit.findMatch(
        barcode: scan.barcode,
        brand: scan.brands,
        productName: scan.productName,
      );
      if (match == null) continue;
      final item = PastScanCounterfeitMatch(
        barcode: scan.barcode,
        productName: scan.productName,
        counterfeit: match,
      );
      if (!dismissed.contains(item.alertKey)) {
        active.add(item);
      }
      if (!notified.contains(item.alertKey)) {
        newlyFound.add(item);
      }
    }

    return PastScanCounterfeitResult(
      activeMatches: active,
      newMatches: newlyFound,
    );
  }

  Future<void> markNotified(List<PastScanCounterfeitMatch> matches) async {
    if (matches.isEmpty) return;
    final current = (_prefs.getStringList(notifiedAlertsKey) ?? const [])
        .toSet();
    current.addAll(matches.map((m) => m.alertKey));
    await _prefs.setStringList(notifiedAlertsKey, current.toList());
  }

  Future<void> dismiss(String alertKey) async {
    final current = (_prefs.getStringList(dismissedAlertsKey) ?? const [])
        .toSet();
    current.add(alertKey);
    await _prefs.setStringList(dismissedAlertsKey, current.toList());
  }
}
