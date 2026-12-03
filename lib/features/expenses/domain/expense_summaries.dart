import '../../../core/utils/date_utils.dart';
import '../../categories/domain/category_entry.dart';
import 'expense_entry.dart';

class DailyExpenseGroup {
  const DailyExpenseGroup({
    required this.date,
    required this.expenses,
    required this.total,
  });

  final DateTime date;
  final List<ExpenseEntry> expenses;
  final int total;
  int get count => expenses.length;
}

class CategorySpend {
  const CategorySpend({
    required this.categoryId,
    required this.label,
    required this.total,
    required this.count,
    required this.percentage,
  });

  final int? categoryId;
  final String label;
  final int total;
  final int count;
  final double percentage;
}

class DayTotal {
  const DayTotal({
    required this.date,
    required this.total,
    required this.count,
  });

  final DateTime date;
  final int total;
  final int count;
}

class ReportSnapshot {
  const ReportSnapshot({
    required this.month,
    required this.total,
    required this.transactionCount,
    required this.averagePerDay,
    required this.days,
    required this.categories,
    this.highestDay,
    this.lowestDay,
  });

  final DateTime month;
  final int total;
  final int transactionCount;
  final int averagePerDay;
  final List<DayTotal> days;
  final List<CategorySpend> categories;
  final DayTotal? highestDay;
  final DayTotal? lowestDay;

  bool get isEmpty => transactionCount == 0;
}

List<DailyExpenseGroup> groupExpensesByDate(
  Iterable<ExpenseEntry> expenses, {
  bool newestFirst = true,
}) {
  final grouped = <DateTime, List<ExpenseEntry>>{};
  for (final expense in expenses) {
    final day = dateOnly(expense.expenseDate);
    grouped.putIfAbsent(day, () => []).add(expense);
  }
  final dates = grouped.keys.toList()
    ..sort((a, b) => newestFirst ? b.compareTo(a) : a.compareTo(b));
  return [
    for (final day in dates)
      DailyExpenseGroup(
        date: day,
        expenses: grouped[day]!
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
        total: grouped[day]!.fold(0, (sum, expense) => sum + expense.amount),
      ),
  ];
}

int totalExpenses(Iterable<ExpenseEntry> expenses) =>
    expenses.fold(0, (sum, expense) => sum + expense.amount);

ReportSnapshot buildReportSnapshot({
  required DateTime month,
  required Iterable<ExpenseEntry> expenses,
  required Iterable<CategoryEntry> categories,
}) {
  final expenseList = expenses.toList(growable: false);
  final total = totalExpenses(expenseList);
  final categoryNames = {
    for (final category in categories) category.id: category.name,
  };

  final groupedByDay = <DateTime, List<ExpenseEntry>>{};
  final groupedByCategory = <int?, List<ExpenseEntry>>{};
  for (final expense in expenseList) {
    groupedByDay
        .putIfAbsent(dateOnly(expense.expenseDate), () => [])
        .add(expense);
    groupedByCategory.putIfAbsent(expense.categoryId, () => []).add(expense);
  }

  final days =
      groupedByDay.entries
          .map(
            (entry) => DayTotal(
              date: entry.key,
              total: totalExpenses(entry.value),
              count: entry.value.length,
            ),
          )
          .toList()
        ..sort((a, b) => a.date.compareTo(b.date));

  DayTotal? highest;
  DayTotal? lowest;
  for (final day in days) {
    if (highest == null || day.total > highest.total) highest = day;
    if (lowest == null || day.total < lowest.total) lowest = day;
  }

  final categorySpends = groupedByCategory.entries.map((entry) {
    final categoryTotal = totalExpenses(entry.value);
    return CategorySpend(
      categoryId: entry.key,
      label: entry.key == null
          ? 'Uncategorized'
          : (categoryNames[entry.key] ?? 'Deleted category'),
      total: categoryTotal,
      count: entry.value.length,
      percentage: total == 0 ? 0 : categoryTotal / total * 100,
    );
  }).toList()..sort((a, b) => b.total.compareTo(a.total));

  return ReportSnapshot(
    month: month,
    total: total,
    transactionCount: expenseList.length,
    averagePerDay: (total / daysInMonth(month)).round(),
    days: days,
    categories: categorySpends,
    highestDay: highest,
    lowestDay: lowest,
  );
}
