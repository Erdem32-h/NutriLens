import 'package:drift/drift.dart';

/// Günlük nefes seti sayacı — kullanıcı + gün başına tek satır. Yalnızca
/// cihazda. `day` yerel tarih (`yyyy-MM-dd`). Yalnız tamamlanan set yazılır.
class BreathingLogs extends Table {
  TextColumn get userId => text()();
  TextColumn get day => text()();
  IntColumn get sets => integer()();

  @override
  Set<Column> get primaryKey => {userId, day};
}
