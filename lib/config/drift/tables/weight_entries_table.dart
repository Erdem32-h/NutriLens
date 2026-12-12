import 'package:drift/drift.dart';

/// Kilo geçmişi — kullanıcı + gün başına tek satır. Yalnızca cihazda.
///
/// `day` yerel tarih (`yyyy-MM-dd`). `targetWeightKg` kaydın yapıldığı andaki
/// hedefin kopyası: ilerleme çubuğunun başlangıcı "şu anki hedefle yapılan ilk
/// kayıt" olarak bundan türetilir. En yeni satırın kilosu her zaman
/// `user_metrics.weight_kg` ile aynıdır (bkz. WeightLocalDataSource).
@DataClassName('WeightEntryRow')
class WeightEntries extends Table {
  TextColumn get userId => text()();
  TextColumn get day => text()();
  RealColumn get weightKg => real()();
  RealColumn get targetWeightKg => real().nullable()();

  @override
  Set<Column> get primaryKey => {userId, day};
}
