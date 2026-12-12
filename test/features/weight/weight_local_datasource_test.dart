import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutrilens/config/drift/app_database.dart';
import 'package:nutrilens/features/weight/data/weight_local_datasource.dart';

void main() {
  late AppDatabase db;
  late WeightLocalDataSource ds;

  Future<void> metrics(String id, double kg, {double? target}) => db
      .into(db.userMetrics)
      .insertOnConflictUpdate(
        UserMetricsCompanion.insert(
          userId: id,
          sex: 'male',
          birthYear: 1990,
          heightCm: 180,
          weightKg: kg,
          targetWeightKg: Value(target),
          activityLevel: 'light',
          updatedAt: DateTime(2026, 11, 1),
        ),
      );
  Future<double> profileWeight(String id) async => (await (db.select(
    db.userMetrics,
  )..where((t) => t.userId.equals(id))).getSingle()).weightKg;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    ds = WeightLocalDataSourceImpl(db);
  });
  tearDown(() => db.close());

  test('ayni gun ikinci giris gunceller, profil kilosu esitlenir', () async {
    await metrics('u', 85, target: 75);
    await ds.log(userId: 'u', now: DateTime(2026, 12, 1, 8), weightKg: 84);
    await ds.log(userId: 'u', now: DateTime(2026, 12, 1, 20), weightKg: 83.5);

    final all = await ds.getAll('u');
    expect(all.single.weightKg, 83.5);
    expect(all.single.targetWeightKg, 75);
    expect(await profileWeight('u'), 83.5);
  });

  test('eski kaydi duzeltmek profil kilosunu degistirmez', () async {
    await metrics('u', 85);
    await ds.log(userId: 'u', now: DateTime(2026, 11, 1), weightKg: 85);
    await ds.log(userId: 'u', now: DateTime(2026, 12, 1), weightKg: 83);
    await ds.edit(userId: 'u', day: '2026-11-01', weightKg: 86);

    expect((await ds.getAll('u')).first.weightKg, 86);
    expect(await profileWeight('u'), 83);
  });

  test('son kaydi silmek oncekine doner; tek kayit silinemez', () async {
    await metrics('u', 85);
    await ds.log(userId: 'u', now: DateTime(2026, 11, 1), weightKg: 85);
    await ds.log(userId: 'u', now: DateTime(2026, 12, 1), weightKg: 83);

    await ds.delete(userId: 'u', day: '2026-12-01');
    expect(await profileWeight('u'), 85);
    await ds.delete(userId: 'u', day: '2026-11-01');
    expect(await ds.getAll('u'), hasLength(1));
  });

  test('recordMetrics yalniz kilo ya da hedef degisince kayit acar', () async {
    await metrics('u', 85, target: 75);
    await ds.recordMetrics(userId: 'u', now: DateTime(2026, 11, 1));
    await ds.recordMetrics(userId: 'u', now: DateTime(2026, 11, 5));
    expect(await ds.getAll('u'), hasLength(1));

    await metrics('u', 85, target: 78);
    await ds.recordMetrics(userId: 'u', now: DateTime(2026, 11, 9));
    final all = await ds.getAll('u');
    expect(all, hasLength(2));
    expect(all.last.targetWeightKg, 78);
  });

  test('misafir devri: bos hesaba tasinir, dolu hesap korunur', () async {
    await metrics('guest', 70);
    await ds.log(userId: 'guest', now: DateTime(2026, 12, 1), weightKg: 70);
    await ds.reassignOwner(fromUserId: 'guest', toUserId: 'a');
    expect((await ds.getAll('a')).single.weightKg, 70);
    expect(await ds.getAll('guest'), isEmpty);

    await ds.log(userId: 'guest', now: DateTime(2026, 12, 9), weightKg: 99);
    await ds.reassignOwner(fromUserId: 'guest', toUserId: 'a');
    expect((await ds.getAll('a')).single.weightKg, 70);
    expect(await ds.getAll('guest'), isEmpty);
  });
}
