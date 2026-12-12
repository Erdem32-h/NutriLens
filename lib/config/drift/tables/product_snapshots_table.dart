import 'package:drift/drift.dart';

/// Baseline snapshot saved when a user favorites a product (Faz D —
/// Ingredient Change Alert). Used to detect meaningful formulation changes
/// when the product is viewed or refreshed later.
@DataClassName('ProductSnapshotRow')
class ProductSnapshots extends Table {
  TextColumn get barcode => text()();
  DateTimeColumn get takenAt => dateTime().withDefault(currentDateAndTime)();
  TextColumn get ingredientsText => text().nullable()();
  RealColumn get sugars => real().nullable()();
  RealColumn get salt => real().nullable()();
  RealColumn get saturatedFat => real().nullable()();
  TextColumn get additivesTags => text().withDefault(const Constant('[]'))();
  TextColumn get allergensTags => text().withDefault(const Constant('[]'))();
  TextColumn get source =>
      text().withDefault(const Constant('Open Food Facts'))();

  @override
  Set<Column> get primaryKey => {barcode};
}
