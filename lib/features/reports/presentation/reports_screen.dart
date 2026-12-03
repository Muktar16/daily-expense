import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/money_utils.dart';
import '../../../core/widgets/centered_content.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/month_picker_dialog.dart';
import '../../../core/widgets/month_switcher.dart';
import '../../categories/domain/category_entry.dart';
import '../../expenses/domain/expense_entry.dart';
import '../../expenses/domain/expense_summaries.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  late DateTime _comparisonA;
  late DateTime _comparisonB;

  @override
  void initState() {
    super.initState();
    final now = monthStart(DateTime.now());
    _comparisonA = now;
    _comparisonB = addMonths(now, -1);
  }

  Future<void> _pickComparisonMonth({required bool first}) async {
    final initial = first ? _comparisonA : _comparisonB;
    final picked = await showMonthPickerDialog(context, initialMonth: initial);
    if (picked == null || !mounted) return;
    setState(() {
      if (first) {
        _comparisonA = picked;
      } else {
        _comparisonB = picked;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final month = ref.watch(reportsMonthProvider);
    final expenses = ref.watch(monthlyExpensesProvider(month));
    final categories = ref.watch(categoriesProvider);
    final categoryList = categories.valueOrNull ?? const <CategoryEntry>[];
    final categoriesById = {
      for (final category in categoryList) category.id: category,
    };

    return Scaffold(
      appBar: AppBar(title: const Text('Reports')),
      body: SafeArea(
        top: false,
        child: CenteredContent(
          child: ListView(
            padding: const EdgeInsets.only(top: 4, bottom: 120),
            children: [
              MonthSwitcher(
                month: month,
                onChanged: (value) =>
                    ref.read(reportsMonthProvider.notifier).state = value,
              ),
              const SizedBox(height: 8),
              expenses.when(
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 80),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, _) => Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text('Could not load reports: $error'),
                  ),
                ),
                data: (items) {
                  final snapshot = buildReportSnapshot(
                    month: month,
                    expenses: items,
                    categories: categoryList,
                  );
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _MonthlyMetrics(snapshot: snapshot),
                      const SizedBox(height: 24),
                      _SectionTitle(
                        title: 'Spending by category',
                        subtitle: snapshot.isEmpty
                            ? null
                            : '${snapshot.categories.length} '
                                  '${snapshot.categories.length == 1 ? 'category' : 'categories'}',
                      ),
                      const SizedBox(height: 10),
                      if (snapshot.isEmpty)
                        Card(
                          child: EmptyState(
                            icon: Icons.pie_chart_outline_rounded,
                            title: 'Nothing to report yet',
                            message:
                                'Add an expense in ${formatMonthYear(month)} to see category and daily insights.',
                            action: FilledButton.icon(
                              onPressed: () =>
                                  context.push('/expense/new?mode=quick'),
                              icon: const Icon(Icons.add_rounded),
                              label: const Text('Add expense'),
                            ),
                          ),
                        )
                      else
                        _CategoryBreakdown(
                          snapshot: snapshot,
                          categoriesById: categoriesById,
                        ),
                      const SizedBox(height: 24),
                      const _SectionTitle(
                        title: 'Daily spending',
                        subtitle: 'Only days with expenses are shown',
                      ),
                      const SizedBox(height: 10),
                      if (snapshot.days.isNotEmpty)
                        _DailyBreakdown(snapshot: snapshot),
                      const SizedBox(height: 24),
                      const _SectionTitle(
                        title: 'Compare months',
                        subtitle: 'Tap either month to change it',
                      ),
                      const SizedBox(height: 10),
                      _MonthComparison(
                        first: _comparisonA,
                        second: _comparisonB,
                        firstExpenses:
                            ref
                                .watch(monthlyExpensesProvider(_comparisonA))
                                .valueOrNull ??
                            const <ExpenseEntry>[],
                        secondExpenses:
                            ref
                                .watch(monthlyExpensesProvider(_comparisonB))
                                .valueOrNull ??
                            const <ExpenseEntry>[],
                        onPickFirst: () => _pickComparisonMonth(first: true),
                        onPickSecond: () => _pickComparisonMonth(first: false),
                      ),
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

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        if (subtitle != null) ...[
          const SizedBox(height: 2),
          Text(
            subtitle!,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}

class _MonthlyMetrics extends StatelessWidget {
  const _MonthlyMetrics({required this.snapshot});

  final ReportSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Total spent',
              style: Theme.of(
                context,
              ).textTheme.labelLarge?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                formatAmount(snapshot.total),
                style: Theme.of(context).textTheme.displaySmall,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _Metric(
                    icon: Icons.receipt_long_outlined,
                    label: 'Transactions',
                    value: '${snapshot.transactionCount}',
                  ),
                ),
                Expanded(
                  child: _Metric(
                    icon: Icons.today_outlined,
                    label: 'Average / day',
                    value: formatAmount(snapshot.averagePerDay),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Divider(color: scheme.outlineVariant.withValues(alpha: 0.6)),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _DayMetric(
                    label: 'Highest day',
                    day: snapshot.highestDay,
                    highlighted: true,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _DayMetric(
                    label: 'Lowest day',
                    day: snapshot.lowestDay,
                    highlighted: false,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(icon, size: 18, color: scheme.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DayMetric extends StatelessWidget {
  const _DayMetric({
    required this.label,
    required this.day,
    required this.highlighted,
  });

  final String label;
  final DayTotal? day;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: highlighted
            ? scheme.primaryContainer.withValues(alpha: 0.4)
            : scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 4),
          Text(
            day == null ? '—' : formatAmount(day!.total),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 1),
          Text(
            day == null ? 'No expenses' : formatDate(day!.date),
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _CategoryBreakdown extends StatelessWidget {
  const _CategoryBreakdown({
    required this.snapshot,
    required this.categoriesById,
  });

  final ReportSnapshot snapshot;
  final Map<int, CategoryEntry> categoriesById;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = [
      for (final spend in snapshot.categories)
        if (categoriesById[spend.categoryId] == null)
          scheme.outline
        else
          Color(categoriesById[spend.categoryId]!.color),
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
        child: Column(
          children: [
            SizedBox(
              height: 190,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  PieChart(
                    PieChartData(
                      sectionsSpace: 2,
                      centerSpaceRadius: 58,
                      startDegreeOffset: -90,
                      sections: [
                        for (var i = 0; i < snapshot.categories.length; i++)
                          PieChartSectionData(
                            value: snapshot.categories[i].total.toDouble(),
                            color: colors[i],
                            radius: 28,
                            showTitle: false,
                          ),
                      ],
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Total',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        formatAmount(snapshot.total),
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            for (var i = 0; i < snapshot.categories.length; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: colors[i],
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      snapshot.categories[i].label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    formatPercent(snapshot.categories[i].percentage),
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 88,
                    child: Text(
                      formatAmount(snapshot.categories[i].total),
                      textAlign: TextAlign.right,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DailyBreakdown extends StatelessWidget {
  const _DailyBreakdown({required this.snapshot});

  final ReportSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final days = snapshot.days.reversed.toList(growable: false);
    final maxTotal = days.fold<int>(
      0,
      (max, day) => day.total > max ? day.total : max,
    );
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < days.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                indent: 16,
                endIndent: 16,
                color: scheme.outlineVariant.withValues(alpha: 0.5),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 13, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              formatDayAndDate(days[i].date),
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${days[i].count} '
                              '${days[i].count == 1 ? 'transaction' : 'transactions'}',
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(color: scheme.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        formatAmount(days[i].total),
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 9),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: Container(
                      height: 6,
                      color: scheme.surfaceContainerHighest.withValues(
                        alpha: 0.7,
                      ),
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: maxTotal == 0
                            ? 0.0
                            : (days[i].total / maxTotal)
                                  .clamp(0.04, 1.0)
                                  .toDouble(),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                scheme.primary,
                                scheme.tertiary.withValues(alpha: 0.85),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MonthComparison extends StatelessWidget {
  const _MonthComparison({
    required this.first,
    required this.second,
    required this.firstExpenses,
    required this.secondExpenses,
    required this.onPickFirst,
    required this.onPickSecond,
  });

  final DateTime first;
  final DateTime second;
  final List<ExpenseEntry> firstExpenses;
  final List<ExpenseEntry> secondExpenses;
  final VoidCallback onPickFirst;
  final VoidCallback onPickSecond;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final firstTotal = totalExpenses(firstExpenses);
    final secondTotal = totalExpenses(secondExpenses);
    final difference = firstTotal - secondTotal;
    final maxTotal = firstTotal > secondTotal ? firstTotal : secondTotal;
    final percent = secondTotal == 0 ? null : (difference / secondTotal * 100);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: _ComparisonMonthButton(
                    month: first,
                    label: 'Month A',
                    color: scheme.primary,
                    onTap: onPickFirst,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Icon(
                    Icons.compare_arrows_rounded,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                Expanded(
                  child: _ComparisonMonthButton(
                    month: second,
                    label: 'Month B',
                    color: scheme.tertiary,
                    onTap: onPickSecond,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _ComparisonBar(
              label: formatMonthShort(first),
              amount: firstTotal,
              maxTotal: maxTotal,
              color: scheme.primary,
            ),
            const SizedBox(height: 12),
            _ComparisonBar(
              label: formatMonthShort(second),
              amount: secondTotal,
              maxTotal: maxTotal,
              color: scheme.tertiary,
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: difference == 0
                    ? scheme.surfaceContainer
                    : (difference > 0
                          ? scheme.errorContainer.withValues(alpha: 0.35)
                          : scheme.primaryContainer.withValues(alpha: 0.4)),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                difference == 0
                    ? 'Both months have the same total.'
                    : '${formatMonthShort(first)} is '
                          '${formatAmount(difference.abs())} '
                          '${difference > 0 ? 'higher' : 'lower'} than '
                          '${formatMonthShort(second)}'
                          '${percent == null ? '.' : ' (${formatPercent(percent.abs())}).'}',
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(height: 1.35),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ComparisonMonthButton extends StatelessWidget {
  const _ComparisonMonthButton({
    required this.month,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final DateTime month;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 64),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        alignment: Alignment.centerLeft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              Icon(Icons.calendar_month_outlined, size: 15, color: color),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  formatMonthShort(month),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ComparisonBar extends StatelessWidget {
  const _ComparisonBar({
    required this.label,
    required this.amount,
    required this.maxTotal,
    required this.color,
  });

  final String label;
  final int amount;
  final int maxTotal;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final fraction = maxTotal == 0 ? 0.0 : amount / maxTotal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ),
            Text(
              formatAmount(amount),
              style: Theme.of(
                context,
              ).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Container(
            height: 8,
            color: Theme.of(
              context,
            ).colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: fraction.clamp(0.0, 1.0),
              child: Container(color: color),
            ),
          ),
        ),
      ],
    );
  }
}
