import 'package:drift/drift.dart';

/// Local-only shopping list entries (Faz C — Akıllı Alışveriş v1).
/// An entry can be free text ("süt"), optionally mapped to a canonical
/// category ("sut"), or bound to a specific product [barcode].
@DataClassName('ShoppingListItemRow')
class ShoppingListItems extends Table {
  TextColumn get id => text()();
  TextColumn get barcode => text().nullable()();
  TextColumn get freeText => text()();
  TextColumn get category => text().nullable()();
  DateTimeColumn get addedAt => dateTime().withDefault(currentDateAndTime)();
  BoolColumn get checked => boolean().withDefault(const Constant(false))();
  RealColumn get priceTry => real().nullable()();
  RealColumn get hpScore => real().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
