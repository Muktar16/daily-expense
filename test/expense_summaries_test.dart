import 'package:daily_expense/core/utils/date_utils.dart';
import 'package:daily_expense/features/categories/domain/category_entry.dart';
import 'package:daily_expense/features/expenses/domain/expense_entry.dart';
import 'package:daily_expense/features/expenses/domain/expense_filter.dart';
import 'package:daily_expense/features/expenses/domain/expense_summaries.dart';
import 'package:flutter_test/flutter_test.dart';

ExpenseEntry expense({
  required int id,
  required int amount,
  required DateTime date,
  String description = 'Expense',
  int? categoryId,
  int minute = 0,
}) {
  final created = date.add(Duration(minutes: minute));
  return ExpenseEntry(
    id: id,
    description: description,
    amount: amount,
    categoryId: categoryId,
    expenseDate: dateOnly(date),
    createdAt: created,
    updatedAt: created,
  );
}

void main() {
  group('date helpers', () {
    test('normalizes dates and computes month boundaries', () {
      final value = DateTime(2026, 12, 3, 17, 45);
      expect(dateOnly(value), DateTime(2026, 12, 3));
      expect(monthStart(value), DateTime(2026, 12));
      expect(monthEndExclusive(value), DateTime(2027, 1));
      expect(addMonths(value, -1), DateTime(2026, 11));
      expect(daysInMonth(DateTime(2026, 2)), 28);
      expect(daysInMonth(DateTime(2028, 2)), 29);
    });

    test('formats friendly date labels', () {
      expect(friendlyDateLabel(DateTime.now()), 'Today');
      expect(
        friendlyDateLabel(DateTime.now().subtract(const Duration(days: 1))),
        'Yesterday',
      );
    });
  });

  group('expense grouping and totals', () {
    final expenses = [
      expense(
        id: 1,
        amount: 60,
        date: DateTime(2026, 12, 3),
        description: 'Nasta',
        categoryId: 1,
        minute: 1,
      ),
      expense(
        id: 2,
        amount: 40,
        date: DateTime(2026, 12, 3),
        description: 'Auto',
        categoryId: 2,
        minute: 2,
      ),
      expense(
        id: 3,
        amount: 75,
        date: DateTime(2026, 12, 2),
        description: 'Dinner',
        categoryId: 1,
        minute: 3,
      ),
    ];

    test('groups by date and computes daily totals', () {
      final groups = groupExpensesByDate(expenses);
      expect(groups, hasLength(2));
      expect(groups.first.date, DateTime(2026, 12, 3));
      expect(groups.first.total, 100);
      expect(groups.first.expenses, hasLength(2));
      expect(groups.last.total, 75);
      expect(totalExpenses(expenses), 175);
    });

    test('builds report snapshot with category and day metrics', () {
      final categories = [
        CategoryEntry(
          id: 1,
          name: 'Food',
          icon: 'restaurant',
          color: 0xFF000000,
          isDefault: true,
          createdAt: DateTime(2026),
          updatedAt: DateTime(2026),
        ),
        CategoryEntry(
          id: 2,
          name: 'Transport',
          icon: 'directions_bus',
          color: 0xFF000000,
          isDefault: true,
          createdAt: DateTime(2026),
          updatedAt: DateTime(2026),
        ),
      ];
      final report = buildReportSnapshot(
        month: DateTime(2026, 12),
        expenses: expenses,
        categories: categories,
      );
      expect(report.total, 175);
      expect(report.transactionCount, 3);
      expect(report.days, hasLength(2));
      expect(report.highestDay?.date, DateTime(2026, 12, 3));
      expect(report.highestDay?.total, 100);
      expect(report.lowestDay?.date, DateTime(2026, 12, 2));
      expect(report.categories.first.label, 'Food');
      expect(report.categories.first.total, 135);
      expect(report.categories.first.percentage, closeTo(77.14, 0.01));
      expect(report.averagePerDay, (175 / 31).round());
    });
  });

  group('expense filter', () {
    test('value equality supports Riverpod provider families', () {
      const a = ExpenseFilter(
        categoryId: 2,
        search: 'tea',
        uncategorizedOnly: false,
      );
      const b = ExpenseFilter(
        categoryId: 2,
        search: 'tea',
        uncategorizedOnly: false,
      );
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a.hasFilters, isTrue);
    });
  });
}
