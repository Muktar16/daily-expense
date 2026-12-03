import 'package:drift/drift.dart';

import '../../../core/utils/date_utils.dart';
import '../../../database/app_database.dart';
import '../domain/expense_entry.dart';
import '../domain/expense_filter.dart';

class ExpenseRepository {
  ExpenseRepository(this._db);

  final AppDatabase _db;

  ExpenseEntry _toDomain(ExpenseRow row) => ExpenseEntry(
    id: row.id,
    description: row.description,
    amount: row.amount,
    categoryId: row.categoryId,
    expenseDate: dateOnly(row.expenseDate),
    note: row.note,
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
  );

  Stream<List<ExpenseEntry>> watchForMonth(DateTime month) {
    final start = monthStart(month);
    return _db
        .watchExpensesInRange(start, monthEndExclusive(start))
        .map((rows) => rows.map(_toDomain).toList(growable: false));
  }

  Stream<List<ExpenseEntry>> watchForDate(DateTime date) {
    final start = dateOnly(date);
    return _db
        .watchExpensesInRange(start, start.add(const Duration(days: 1)))
        .map((rows) => rows.map(_toDomain).toList(growable: false));
  }

  Stream<List<ExpenseEntry>> watchFiltered(ExpenseFilter filter) {
    return _db
        .watchFilteredExpenses(
          start: filter.start,
          endExclusive: filter.endExclusive,
          categoryId: filter.categoryId,
          uncategorizedOnly: filter.uncategorizedOnly,
          search: filter.search,
        )
        .map((rows) => rows.map(_toDomain).toList(growable: false));
  }

  Future<ExpenseEntry?> byId(int id) async {
    final row = await _db.expenseById(id);
    return row == null ? null : _toDomain(row);
  }

  Future<int> create({
    required String description,
    required int amount,
    required DateTime expenseDate,
    int? categoryId,
    String? note,
  }) {
    final now = DateTime.now();
    return _db.insertExpense(
      ExpensesCompanion.insert(
        description: description.trim(),
        amount: amount,
        expenseDate: dateOnly(expenseDate),
        createdAt: now,
        updatedAt: now,
        categoryId: Value(categoryId),
        note: Value(_cleanNote(note)),
      ),
    );
  }

  Future<void> update(ExpenseEntry expense) {
    return _db.updateExpense(
      ExpensesCompanion(
        id: Value(expense.id),
        description: Value(expense.description.trim()),
        amount: Value(expense.amount),
        expenseDate: Value(dateOnly(expense.expenseDate)),
        createdAt: Value(expense.createdAt),
        updatedAt: Value(DateTime.now()),
        categoryId: Value(expense.categoryId),
        note: Value(_cleanNote(expense.note)),
      ),
    );
  }

  Future<void> delete(int id) => _db.deleteExpense(id);

  Future<({int total, int count})> monthlyTotal(DateTime month) {
    final start = monthStart(month);
    return _db.aggregateExpenses(start, monthEndExclusive(start));
  }

  Future<List<({DateTime day, int total, int count})>> dailyTotals(
    DateTime month,
  ) {
    final start = monthStart(month);
    return _db.dailyTotals(start, monthEndExclusive(start));
  }

  String? _cleanNote(String? note) {
    final trimmed = note?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }
}
