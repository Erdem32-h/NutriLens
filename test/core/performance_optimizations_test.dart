import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/config/drift/app_database.dart';
import 'package:nutrilens/core/services/hp_score_calculator.dart';
import 'package:nutrilens/features/additive/data/datasources/additive_local_datasource.dart';
import 'package:nutrilens/features/history/data/datasources/scan_history_local_datasource.dart';
import 'package:nutrilens/features/product/domain/entities/nutriments_entity.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  test('ScanHistoryLocalDataSource.countByUser counts per user', () async {
    final ds = ScanHistoryLocalDataSourceImpl(db);
    await ds.addScan(userId: 'u1', barcode: '8690001');
    await ds.addScan(userId: 'u1', barcode: '8690002');
    await ds.addScan(userId: 'u2', barcode: '8690003');

    expect(await ds.countByUser('u1'), 2);
    expect(await ds.countByUser('u2'), 1);
    expect(await ds.countByUser('u3'), 0);
  });

  test(
    'AdditiveLocalDataSource.seedFromJson batch-inserts and upserts',
    () async {
      final ds = AdditiveLocalDataSourceImpl(db);
      expect(await ds.isSeedRequired(), isTrue);

      final jsonV1 = jsonEncode({
        'additives': [
          {
            'id': 'a1',
            'e_number': 'E322',
            'name_en': 'Lecithins',
            'name_tr': 'Lesitin',
            'category': 'emulsifier',
            'risk_level': 1,
            'risk_label': 'safe',
          },
          {
            'id': 'a2',
            'e_number': 'E621',
            'name_en': 'Monosodium glutamate',
            'name_tr': 'Monosodyum glutamat',
            'category': 'flavour_enhancer',
            'risk_level': 4,
            'risk_label': 'high',
          },
        ],
      });

      await ds.seedFromJson(jsonV1);
      expect(await ds.isSeedRequired(), isFalse);
      final loaded = await ds.getAdditivesByCodes(['en:e322', 'E621']);
      expect(loaded.length, 2);
      expect(loaded.firstWhere((a) => a.eNumber == 'E322').riskLevel, 1);
      expect(loaded.firstWhere((a) => a.eNumber == 'E621').riskLevel, 4);

      // Upsert updates existing row without duplicating.
      final jsonV2 = jsonEncode({
        'additives': [
          {
            'id': 'a1',
            'e_number': 'E322',
            'name_en': 'Lecithins',
            'name_tr': 'Soya Lesitini',
            'category': 'emulsifier',
            'risk_level': 2,
            'risk_label': 'low',
          },
        ],
      });
      await ds.seedFromJson(jsonV2);
      final updated = await ds.getAdditiveByCode('E322');
      expect(updated?.riskLevel, 2);
      expect(updated?.nameTr, 'Soya Lesitini');
    },
  );

  test(
    'HpScoreCalculator sees additives seeded after an earlier empty-DB call and caches consistently',
    () async {
      final calculator = HpScoreCalculator(db);
      final additivesDs = AdditiveLocalDataSourceImpl(db);

      // Call before seeding (empty DB must not be sticky-cached).
      final preSeed = await calculator.calculateFull(
        additivesTags: const [],
        nutriments: const NutrimentsEntity(energyKcal: 100),
        novaGroup: 4,
        ingredientsText: 'Su, Monosodyum glutamat',
      );
      expect(preSeed.chemicalLoad, 0.0);

      // Now seed risk-level 4 additive.
      await additivesDs.seedFromJson(
        jsonEncode({
          'additives': [
            {
              'id': 'a2',
              'e_number': 'E621',
              'name_en': 'Monosodium glutamate',
              'name_tr': 'Monosodyum glutamat',
              'category': 'flavour_enhancer',
              'risk_level': 4,
              'risk_label': 'high',
            },
          ],
        }),
      );

      final firstPostSeed = await calculator.calculateFull(
        additivesTags: const [],
        nutriments: const NutrimentsEntity(energyKcal: 100),
        novaGroup: 4,
        ingredientsText: 'Su, Monosodyum glutamat',
      );
      final secondPostSeed = await calculator.calculateFull(
        additivesTags: const [],
        nutriments: const NutrimentsEntity(energyKcal: 100),
        novaGroup: 4,
        ingredientsText: 'Su, Monosodyum glutamat',
      );

      expect(firstPostSeed.chemicalLoad, greaterThan(0.0));
      expect(secondPostSeed.chemicalLoad, firstPostSeed.chemicalLoad);
      expect(secondPostSeed.hpScore, firstPostSeed.hpScore);
    },
  );
}
