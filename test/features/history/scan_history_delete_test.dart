import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/config/drift/app_database.dart';
import 'package:nutrilens/features/history/data/datasources/scan_history_local_datasource.dart';

/// Regression: the history list merges remote rows (Supabase ids) with
/// local Drift rows (own uuids) by barcode, and remote rows win. Deleting
/// a merged row by its remote id never matched the local row, so the scan
/// came back on the next rebuild. Deletion must key on (user, barcode) —
/// the unique key both stores share.
void main() {
  late AppDatabase db;
  late ScanHistoryLocalDataSourceImpl ds;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    ds = ScanHistoryLocalDataSourceImpl(db);
  });

  tearDown(() => db.close());

  test('deleting a merged (remote-id) row removes the local copy', () async {
    await ds.addScan(userId: 'u1', barcode: '8690000000001', hpScore: 70);
    final local = await ds.getHistory(userId: 'u1');
    expect(local.single.id, isNot('remote-uuid'));

    await ds.deleteScan(userId: 'u1', barcode: '8690000000001');

    expect(await ds.getHistory(userId: 'u1'), isEmpty);
  });

  test('only deletes the given user\'s row for that barcode', () async {
    await ds.addScan(userId: 'u1', barcode: '8690000000001');
    await ds.addScan(userId: 'u1', barcode: '8690000000002');
    await ds.addScan(userId: 'u2', barcode: '8690000000001');

    await ds.deleteScan(userId: 'u1', barcode: '8690000000001');

    final u1 = await ds.getHistory(userId: 'u1');
    expect(u1.map((e) => e.barcode), ['8690000000002']);
    expect(await ds.countByUser('u2'), 1);
  });
}
