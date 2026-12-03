import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../core/constants/app_constants.dart';
import 'seed_data.dart';
import 'tables.dart';

part 'app_database.g.dart';

/// Local, offline-only SQLite database.
@DriftDatabase(tables: [Categories, Expenses, Settings])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  /// Used by tests with an in-memory executor.
  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) async {
      await migrator.createAll();
      final now = DateTime.now();
      await batch((batch) {
        batch.insertAll(categories, [
          for (final seed in defaultCategorySeeds)
            CategoriesCompanion.insert(
              name: seed.name,
              icon: seed.icon,
              color: seed.color,
              isDefault: const Value(true),
              createdAt: now,
              updatedAt: now,
            ),
        ]);
        batch.insertAll(settings, [
          SettingsCompanion.insert(
            key: 'currency',
            value: AppConstants.currencyCode,
          ),
          SettingsCompanion.insert(key: 'themeMode', value: 'system'),
          SettingsCompanion.insert(
            key: 'firstDayOfWeek',
            value: '${DateTime.monday}',
          ),
        ]);
      });
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  // ---------------------------------------------------------------------------
  // Expense queries
  // ---------------------------------------------------------------------------

  Stream<List<ExpenseRow>> watchExpensesInRange(
    DateTime start,
    DateTime endExclusive,
  ) {
    final query = select(expenses)
      ..where(
        (row) =>
            row.expenseDate.isBiggerOrEqualValue(start) &
            row.expenseDate.isSmallerThanValue(endExclusive),
      )
      ..orderBy([
        (row) => OrderingTerm.desc(row.expenseDate),
        (row) => OrderingTerm.desc(row.createdAt),
      ]);
    return query.watch();
  }

  Future<List<ExpenseRow>> expensesInRange(
    DateTime start,
    DateTime endExclusive,
  ) {
    final query = select(expenses)
      ..where(
        (row) =>
            row.expenseDate.isBiggerOrEqualValue(start) &
            row.expenseDate.isSmallerThanValue(endExclusive),
      )
      ..orderBy([
        (row) => OrderingTerm.desc(row.expenseDate),
        (row) => OrderingTerm.desc(row.createdAt),
      ]);
    return query.get();
  }

  Stream<List<ExpenseRow>> watchRecentExpenses({int limit = 50}) {
    final query = select(expenses)
      ..orderBy([
        (row) => OrderingTerm.desc(row.expenseDate),
        (row) => OrderingTerm.desc(row.createdAt),
      ])
      ..limit(limit);
    return query.watch();
  }

  Stream<List<ExpenseRow>> watchFilteredExpenses({
    DateTime? start,
    DateTime? endExclusive,
    int? categoryId,
    bool uncategorizedOnly = false,
    String search = '',
  }) {
    final query = select(expenses);
    Expression<bool>? predicate;

    if (start != null) {
      predicate = expenses.expenseDate.isBiggerOrEqualValue(start);
    }
    if (endExclusive != null) {
      final end = expenses.expenseDate.isSmallerThanValue(endExclusive);
      predicate = predicate == null ? end : predicate & end;
    }
    if (uncategorizedOnly) {
      final uncategorized = expenses.categoryId.isNull();
      predicate = predicate == null ? uncategorized : predicate & uncategorized;
    } else if (categoryId != null) {
      final category = expenses.categoryId.equals(categoryId);
      predicate = predicate == null ? category : predicate & category;
    }
    final trimmedSearch = search.trim();
    if (trimmedSearch.isNotEmpty) {
      final match = expenses.description.lower().contains(
        trimmedSearch.toLowerCase(),
      );
      predicate = predicate == null ? match : predicate & match;
    }

    if (predicate != null) {
      query.where((_) => predicate!);
    }
    query.orderBy([
      (row) => OrderingTerm.desc(row.expenseDate),
      (row) => OrderingTerm.desc(row.createdAt),
    ]);
    return query.watch();
  }

  Stream<ExpenseRow?> watchExpense(int id) {
    return (select(
      expenses,
    )..where((row) => row.id.equals(id))).watchSingleOrNull();
  }

  Future<ExpenseRow?> expenseById(int id) {
    return (select(
      expenses,
    )..where((row) => row.id.equals(id))).getSingleOrNull();
  }

  Future<int> insertExpense(ExpensesCompanion entry) =>
      into(expenses).insert(entry);

  Future<bool> updateExpense(ExpensesCompanion entry) =>
      update(expenses).replace(entry);

  Future<int> deleteExpense(int id) =>
      (delete(expenses)..where((row) => row.id.equals(id))).go();

  Future<int> deleteAllExpenses() => delete(expenses).go();

  /// SQL-level aggregation used by reports and tests.
  Future<({int total, int count})> aggregateExpenses(
    DateTime start,
    DateTime endExclusive,
  ) async {
    final total = expenses.amount.sum();
    final count = expenses.id.count();
    final query = selectOnly(expenses)
      ..addColumns([total, count])
      ..where(
        expenses.expenseDate.isBiggerOrEqualValue(start) &
            expenses.expenseDate.isSmallerThanValue(endExclusive),
      );
    final row = await query.getSingle();
    return (total: row.read(total) ?? 0, count: row.read(count) ?? 0);
  }

  Future<List<({DateTime day, int total, int count})>> dailyTotals(
    DateTime start,
    DateTime endExclusive,
  ) async {
    final total = expenses.amount.sum();
    final count = expenses.id.count();
    final query = selectOnly(expenses)
      ..addColumns([expenses.expenseDate, total, count])
      ..where(
        expenses.expenseDate.isBiggerOrEqualValue(start) &
            expenses.expenseDate.isSmallerThanValue(endExclusive),
      )
      ..groupBy([expenses.expenseDate])
      ..orderBy([OrderingTerm.asc(expenses.expenseDate)]);
    final rows = await query.get();
    return [
      for (final row in rows)
        (
          day: row.read(expenses.expenseDate)!,
          total: row.read(total) ?? 0,
          count: row.read(count) ?? 0,
        ),
    ];
  }

  Future<List<({int? categoryId, int total, int count})>> categoryTotals(
    DateTime start,
    DateTime endExclusive,
  ) async {
    final total = expenses.amount.sum();
    final count = expenses.id.count();
    final query = selectOnly(expenses)
      ..addColumns([expenses.categoryId, total, count])
      ..where(
        expenses.expenseDate.isBiggerOrEqualValue(start) &
            expenses.expenseDate.isSmallerThanValue(endExclusive),
      )
      ..groupBy([expenses.categoryId])
      ..orderBy([OrderingTerm.desc(total)]);
    final rows = await query.get();
    return [
      for (final row in rows)
        (
          categoryId: row.read(expenses.categoryId),
          total: row.read(total) ?? 0,
          count: row.read(count) ?? 0,
        ),
    ];
  }

  // ---------------------------------------------------------------------------
  // Category queries
  // ---------------------------------------------------------------------------

  Stream<List<CategoryRow>> watchCategories() {
    return (select(
      categories,
    )..orderBy([(row) => OrderingTerm.asc(row.name)])).watch();
  }

  Future<List<CategoryRow>> allCategories() {
    return (select(
      categories,
    )..orderBy([(row) => OrderingTerm.asc(row.name)])).get();
  }

  Future<int> insertCategory(CategoriesCompanion entry) =>
      into(categories).insert(entry);

  Future<bool> updateCategory(CategoriesCompanion entry) =>
      update(categories).replace(entry);

  Future<int> deleteCategory(int id) =>
      (delete(categories)..where((row) => row.id.equals(id))).go();

  // ---------------------------------------------------------------------------
  // Settings
  // ---------------------------------------------------------------------------

  Future<Map<String, String>> readSettings() async {
    final rows = await select(settings).get();
    return {for (final row in rows) row.key: row.value};
  }

  Future<void> writeSetting(String key, String value) {
    return into(
      settings,
    ).insertOnConflictUpdate(SettingsCompanion.insert(key: key, value: value));
  }

  Future<void> writeSettings(Map<String, String> values) async {
    await transaction(() async {
      for (final entry in values.entries) {
        await into(settings).insertOnConflictUpdate(
          SettingsCompanion.insert(key: entry.key, value: entry.value),
        );
      }
    });
  }

  Future<void> deleteAllSettings() => delete(settings).go();

  // ---------------------------------------------------------------------------
  // Backup support
  // ---------------------------------------------------------------------------

  Future<List<ExpenseRow>> allExpenses() {
    return (select(expenses)..orderBy([
          (row) => OrderingTerm.asc(row.expenseDate),
          (row) => OrderingTerm.asc(row.id),
        ]))
        .get();
  }

  Future<void> replaceAllData({
    required List<CategoriesCompanion> newCategories,
    required List<ExpensesCompanion> newExpenses,
    required Map<String, String> newSettings,
  }) async {
    await transaction(() async {
      await delete(expenses).go();
      await delete(categories).go();
      await delete(settings).go();

      final categoryIds = <int, int>{};
      for (final category in newCategories) {
        final oldId = category.id.present ? category.id.value : null;
        final newId = await into(categories).insert(category);
        if (oldId != null) categoryIds[oldId] = newId;
      }
      for (final expense in newExpenses) {
        var mapped = expense;
        if (expense.categoryId.present && expense.categoryId.value != null) {
          final oldCategoryId = expense.categoryId.value!;
          mapped = expense.copyWith(
            categoryId: Value(categoryIds[oldCategoryId]),
          );
        }
        await into(expenses).insert(mapped);
      }
      for (final entry in newSettings.entries) {
        await into(settings).insertOnConflictUpdate(
          SettingsCompanion.insert(key: entry.key, value: entry.value),
        );
      }
    });
  }

  Future<void> insertExpenses(List<ExpensesCompanion> entries) async {
    await batch((batch) => batch.insertAll(expenses, entries));
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final directory = await getApplicationDocumentsDirectory();
    final file = File(p.join(directory.path, AppConstants.databaseName));
    return NativeDatabase.createInBackground(file);
  });
}
