import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/config/drift/app_database.dart';
import 'package:nutrilens/features/counterfeit/data/datasources/counterfeit_local_datasource.dart';
import 'package:nutrilens/features/counterfeit/data/services/past_scan_counterfeit_checker.dart';
import 'package:nutrilens/features/counterfeit/domain/entities/counterfeit_entity.dart';
import 'package:nutrilens/features/history/data/datasources/scan_history_local_datasource.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  test(
    'detects past scan counterfeit matches, deduplicates notifications, and respects dismiss',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final history = ScanHistoryLocalDataSourceImpl(db);
      final counterfeit = CounterfeitLocalDataSourceImpl(db);

      await db
          .into(db.foodProducts)
          .insert(
            FoodProductsCompanion.insert(
              barcode: '8690001',
              productName: const Value('Süzme Zeytinyağı'),
              brands: const Value('SahteMarka'),
            ),
          );
      await history.addScan(userId: 'u1', barcode: '8690001');
      await history.addScan(userId: 'u1', barcode: '8690002');

      await counterfeit.replaceAll([
        const CounterfeitEntity(
          id: 'cf-1',
          brandName: 'SahteMarka',
          productName: 'Zeytinyağı',
          violationType: 'Tağşiş',
          barcode: '8690001',
        ),
      ]);

      final checker = PastScanCounterfeitChecker(
        history: history,
        counterfeit: counterfeit,
        prefs: prefs,
      );

      final first = await checker.check(userId: 'u1');
      expect(first.activeMatches.length, 1);
      expect(first.activeMatches.first.barcode, '8690001');
      expect(first.newMatches.length, 1);

      await checker.markNotified(first.newMatches);

      final second = await checker.check(userId: 'u1');
      expect(second.activeMatches.length, 1);
      expect(second.newMatches, isEmpty);

      await checker.dismiss(first.activeMatches.first.alertKey);

      final third = await checker.check(userId: 'u1');
      expect(third.activeMatches, isEmpty);
    },
  );
}
