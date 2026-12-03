import 'package:drift/drift.dart';

/// Categories are optional for expenses. Deleting a category leaves its
/// expenses intact and simply marks them as uncategorized.
@DataClassName('CategoryRow')
@TableIndex(name: 'categories_name_unique', columns: {#name}, unique: true)
class Categories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 60)();
  TextColumn get icon => text().withLength(min: 1, max: 40)();
  IntColumn get color => integer()();
  BoolColumn get isDefault => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}

/// Money is stored as whole BDT Taka in an integer column. No floating-point
/// values are used for financial data.
@DataClassName('ExpenseRow')
@TableIndex(name: 'expenses_date_idx', columns: {#expenseDate})
@TableIndex(name: 'expenses_category_idx', columns: {#categoryId})
class Expenses extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get description => text().withLength(min: 1, max: 500)();
  IntColumn get amount => integer()();
  IntColumn get categoryId => integer().nullable().references(
    Categories,
    #id,
    onDelete: KeyAction.setNull,
  )();
  DateTimeColumn get expenseDate => dateTime()();
  TextColumn get note => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}

/// Small key-value store for app preferences.
@DataClassName('SettingRow')
class Settings extends Table {
  TextColumn get key => text().withLength(min: 1, max: 80)();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}
