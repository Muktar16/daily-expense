import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/money_utils.dart';
import '../../../core/widgets/centered_content.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/expense_day_card.dart';
import '../../../core/widgets/month_switcher.dart';
import '../../categories/domain/category_entry.dart';
import '../../expenses/domain/expense_entry.dart';
import '../../expenses/domain/expense_summaries.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = ref.watch(dashboardMonthProvider);
    final expenses = ref.watch(monthlyExpensesProvider(month));
    final todayExpenses = ref.watch(todayExpensesProvider);
    final yesterdayExpenses = ref.watch(yesterdayExpensesProvider);
    final categories = ref.watch(categoriesProvider);

    final categoryMap = {
      for (final category in categories.valueOrNull ?? const <CategoryEntry>[])
        category.id: category,
    };

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Daily Expense'),
            Text(
              formatDayAndDate(DateTime.now()),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: CenteredContent(
          child: ListView(
            padding: const EdgeInsets.only(bottom: 108),
            children: [
              const SizedBox(height: 4),
              MonthSwitcher(
                month: month,
                onChanged: (value) =>
                    ref.read(dashboardMonthProvider.notifier).state = value,
              ),
              const SizedBox(height: 8),
              expenses.when(
                loading: () => const _SummaryLoading(),
                error: (error, _) =>
                    Card(child: ErrorView(message: error.toString())),
                data: (items) {
                  final todayTotal = totalExpenses(
                    todayExpenses.valueOrNull ?? const <ExpenseEntry>[],
                  );
                  final yesterdayTotal = totalExpenses(
                    yesterdayExpenses.valueOrNull ?? const <ExpenseEntry>[],
                  );
                  return _MonthlySummary(
                    month: month,
                    total: totalExpenses(items),
                    count: items.length,
                    todayTotal: todayTotal,
                    yesterdayTotal: yesterdayTotal,
                  );
                },
              ),
              const SizedBox(height: 16),
              _QuickActions(
                onQuickAdd: () => context.push('/expense/new?mode=quick'),
                onFullForm: () => context.push('/expense/new?mode=form'),
              ),
              const SizedBox(height: 26),
              _RecentHeader(
                count: expenses.valueOrNull?.length ?? 0,
                onViewAll: () => context.go('/history'),
              ),
              const SizedBox(height: 10),
              expenses.when(
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, _) =>
                    Card(child: ErrorView(message: error.toString())),
                data: (items) {
                  if (items.isEmpty) {
                    return Card(
                      child: EmptyState(
                        icon: Icons.edit_note_rounded,
                        title: 'No expenses this month',
                        message:
                            'Start with a quick entry like Nasta = 60. It takes a few seconds.',
                        action: FilledButton.icon(
                          onPressed: () =>
                              context.push('/expense/new?mode=quick'),
                          icon: const Icon(Icons.bolt_rounded),
                          label: const Text('Add your first expense'),
                        ),
                      ),
                    );
                  }
                  final groups = groupExpensesByDate(items);
                  final visibleGroups = groups.take(4).toList();
                  return Column(
                    children: [
                      for (var i = 0; i < visibleGroups.length; i++) ...[
                        if (i > 0) const SizedBox(height: 12),
                        ExpenseDayCard(
                          group: visibleGroups[i],
                          categoriesById: categoryMap,
                          onEdit: (expense) =>
                              context.push('/expense/${expense.id}/edit'),
                        ),
                      ],
                      if (groups.length > visibleGroups.length) ...[
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: () => context.go('/history'),
                          icon: const Icon(Icons.receipt_long_outlined),
                          label: Text('View all ${items.length} expenses'),
                        ),
                      ],
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MonthlySummary extends StatelessWidget {
  const _MonthlySummary({
    required this.month,
    required this.total,
    required this.count,
    required this.todayTotal,
    required this.yesterdayTotal,
  });

  final DateTime month;
  final int total;
  final int count;
  final int todayTotal;
  final int yesterdayTotal;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final foreground = scheme.onPrimary;
    return Container(
      decoration: BoxDecoration(
        color: scheme.primary,
        borderRadius: BorderRadius.circular(24),
      ),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Spent in ${formatMonthYear(month)}',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: foreground.withValues(alpha: 0.8),
                  ),
                ),
              ),
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: foreground.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.account_balance_wallet_outlined,
                  color: foreground,
                  size: 20,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              formatAmount(total),
              style: Theme.of(context).textTheme.displaySmall?.copyWith(
                color: foreground,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '$count ${count == 1 ? 'transaction' : 'transactions'}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: foreground.withValues(alpha: 0.76),
            ),
          ),
          const SizedBox(height: 16),
          Divider(color: foreground.withValues(alpha: 0.18), height: 1),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _MiniStat(
                  label: 'Today',
                  value: formatAmount(todayTotal),
                  foreground: foreground,
                ),
              ),
              Container(
                height: 32,
                width: 1,
                color: foreground.withValues(alpha: 0.18),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _MiniStat(
                  label: 'Yesterday',
                  value: formatAmount(yesterdayTotal),
                  foreground: foreground,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.label,
    required this.value,
    required this.foreground,
  });

  final String label;
  final String value;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: foreground.withValues(alpha: 0.7),
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            color: foreground,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({required this.onQuickAdd, required this.onFullForm});

  final VoidCallback onQuickAdd;
  final VoidCallback onFullForm;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: FilledButton.icon(
            onPressed: onQuickAdd,
            icon: const Icon(Icons.bolt_rounded),
            label: const Text('Quick add'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: onFullForm,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Full form'),
          ),
        ),
      ],
    );
  }
}

class _RecentHeader extends StatelessWidget {
  const _RecentHeader({required this.count, required this.onViewAll});

  final int count;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            'Recent expenses',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        if (count > 0)
          TextButton(onPressed: onViewAll, child: const Text('View all')),
      ],
    );
  }
}

class _SummaryLoading extends StatelessWidget {
  const _SummaryLoading();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 196,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(24),
      ),
      child: const Center(child: CircularProgressIndicator()),
    );
  }
}
