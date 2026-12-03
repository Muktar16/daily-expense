import 'package:material_ui/material_ui.dart';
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
            padding: const EdgeInsets.only(bottom: 100),
            children: [
              const SizedBox(height: 2),
              MonthSwitcher(
                month: month,
                onChanged: (value) =>
                    ref.read(dashboardMonthProvider.notifier).state = value,
              ),
              const SizedBox(height: 6),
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
                  final monthTotal = totalExpenses(items);
                  return _MonthlySummary(
                    month: month,
                    total: monthTotal,
                    count: items.length,
                    todayTotal: todayTotal,
                    yesterdayTotal: yesterdayTotal,
                    averagePerDay: (monthTotal / daysInMonth(month)).round(),
                  );
                },
              ),
              const SizedBox(height: 12),
              _QuickActions(
                onQuickAdd: () => context.push('/expense/new?mode=quick'),
                onFullForm: () => context.push('/expense/new?mode=form'),
              ),
              const SizedBox(height: 16),
              _RecentHeader(
                count: expenses.valueOrNull?.length ?? 0,
                onViewAll: () => context.go('/history'),
              ),
              const SizedBox(height: 8),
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
                        if (i > 0) const SizedBox(height: 10),
                        ExpenseDayCard(
                          group: visibleGroups[i],
                          categoriesById: categoryMap,
                          onEdit: (expense) =>
                              context.push('/expense/${expense.id}/edit'),
                        ),
                      ],
                      if (groups.length > visibleGroups.length) ...[
                        const SizedBox(height: 10),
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
    required this.averagePerDay,
  });

  final DateTime month;
  final int total;
  final int count;
  final int todayTotal;
  final int yesterdayTotal;
  final int averagePerDay;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final foreground = scheme.onPrimary;
    final gradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: isDark
          ? [
              Color.lerp(scheme.primary, Colors.black, 0.05)!,
              Color.lerp(scheme.primary, Colors.black, 0.55)!,
            ]
          : [
              scheme.primary,
              Color.lerp(scheme.primary, const Color(0xFF0A3A2C), 0.55)!,
            ],
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: DecoratedBox(
        decoration: BoxDecoration(gradient: gradient),
        child: Stack(
          children: [
            Positioned(
              right: -36,
              top: -52,
              child: _GlowCircle(
                size: 150,
                color: foreground.withValues(alpha: 0.07),
              ),
            ),
            Positioned(
              right: 42,
              bottom: -58,
              child: _GlowCircle(
                size: 112,
                color: foreground.withValues(alpha: 0.05),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Spent in ${formatMonthYear(month)}',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: foreground.withValues(alpha: 0.82),
                          ),
                        ),
                      ),
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: foreground.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Icon(
                          Icons.account_balance_wallet_outlined,
                          color: foreground,
                          size: 19,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      formatAmount(total),
                      style: theme.textTheme.displaySmall?.copyWith(
                        color: foreground,
                        fontSize: 34,
                      ),
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    count == 0
                        ? 'No transactions yet'
                        : '$count ${count == 1 ? 'transaction' : 'transactions'}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: foreground.withValues(alpha: 0.76),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Divider(color: foreground.withValues(alpha: 0.18), height: 1),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _MiniStat(
                          label: 'Today',
                          value: formatAmount(todayTotal),
                          foreground: foreground,
                        ),
                      ),
                      _StatDivider(color: foreground),
                      Expanded(
                        child: _MiniStat(
                          label: 'Yesterday',
                          value: formatAmount(yesterdayTotal),
                          foreground: foreground,
                        ),
                      ),
                      _StatDivider(color: foreground),
                      Expanded(
                        child: _MiniStat(
                          label: 'Avg / day',
                          value: formatAmount(averagePerDay),
                          foreground: foreground,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GlowCircle extends StatelessWidget {
  const _GlowCircle({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
    );
  }
}

class _StatDivider extends StatelessWidget {
  const _StatDivider({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 26,
      width: 1,
      margin: const EdgeInsets.symmetric(horizontal: 10),
      color: color.withValues(alpha: 0.16),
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
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: foreground.withValues(alpha: 0.7),
          ),
        ),
        const SizedBox(height: 1),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            maxLines: 1,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: foreground,
              fontWeight: FontWeight.w700,
            ),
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
          child: _QuickActionCard(
            icon: Icons.bolt_rounded,
            title: 'Quick add',
            subtitle: 'One-line entry',
            primary: true,
            onTap: onQuickAdd,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _QuickActionCard(
            icon: Icons.edit_note_rounded,
            title: 'Full form',
            subtitle: 'Add all details',
            primary: false,
            onTap: onFullForm,
          ),
        ),
      ],
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.primary,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool primary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final foreground = primary ? scheme.onPrimary : scheme.onSurface;
    final muted = primary
        ? scheme.onPrimary.withValues(alpha: 0.78)
        : scheme.onSurfaceVariant;
    return Material(
      color: primary ? scheme.primary : scheme.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: primary
                ? null
                : Border.all(
                    color: scheme.outlineVariant.withValues(alpha: 0.7),
                  ),
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: primary
                      ? scheme.onPrimary.withValues(alpha: 0.16)
                      : scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  icon,
                  size: 19,
                  color: primary ? scheme.onPrimary : scheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: foreground,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(
                        context,
                      ).textTheme.labelSmall?.copyWith(color: muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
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
          TextButton(
            onPressed: onViewAll,
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              minimumSize: const Size(0, 32),
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            child: const Text('View all'),
          ),
      ],
    );
  }
}

class _SummaryLoading extends StatelessWidget {
  const _SummaryLoading();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 170,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(24),
      ),
      child: const Center(child: CircularProgressIndicator()),
    );
  }
}
