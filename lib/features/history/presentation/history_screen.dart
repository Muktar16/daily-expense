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
import '../../expenses/domain/expense_filter.dart';
import '../../expenses/domain/expense_summaries.dart';

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  final _searchController = TextEditingController();
  late DateTime _month;
  DateTime? _rangeStart;
  DateTime? _rangeEndExclusive;
  int? _categoryId;
  bool _uncategorizedOnly = false;

  @override
  void initState() {
    super.initState();
    _month = monthStart(DateTime.now());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  ExpenseFilter get _filter => ExpenseFilter(
    start: _rangeStart ?? monthStart(_month),
    endExclusive: _rangeEndExclusive ?? monthEndExclusive(_month),
    categoryId: _categoryId,
    uncategorizedOnly: _uncategorizedOnly,
    search: _searchController.text.trim(),
  );

  bool get _hasCustomRange => _rangeStart != null && _rangeEndExclusive != null;

  bool get _hasAnyFilter =>
      _hasCustomRange ||
      _categoryId != null ||
      _uncategorizedOnly ||
      _searchController.text.trim().isNotEmpty;

  Future<void> _pickRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: now.add(const Duration(days: 365 * 5)),
      initialDateRange: _hasCustomRange
          ? DateTimeRange(
              start: _rangeStart!,
              end: _rangeEndExclusive!.subtract(const Duration(days: 1)),
            )
          : DateTimeRange(
              start: monthStart(_month),
              end: now.isBefore(monthEndExclusive(_month))
                  ? dateOnly(now)
                  : monthEndExclusive(_month).subtract(const Duration(days: 1)),
            ),
      helpText: 'Filter by date range',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _rangeStart = dateOnly(picked.start);
      _rangeEndExclusive = dateOnly(picked.end).add(const Duration(days: 1));
    });
  }

  Future<void> _pickCategory(List<CategoryEntry> categories) async {
    final result = await showModalBottomSheet<({int? id, bool uncategorized})>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.only(bottom: 12),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                child: Text(
                  'Filter by category',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              ListTile(
                leading: const Icon(Icons.apps_rounded),
                title: const Text('All categories'),
                trailing: _categoryId == null && !_uncategorizedOnly
                    ? const Icon(Icons.check_rounded)
                    : null,
                onTap: () =>
                    Navigator.of(context).pop((id: null, uncategorized: false)),
              ),
              ListTile(
                leading: const Icon(Icons.remove_circle_outline),
                title: const Text('Uncategorized'),
                trailing: _uncategorizedOnly
                    ? const Icon(Icons.check_rounded)
                    : null,
                onTap: () =>
                    Navigator.of(context).pop((id: null, uncategorized: true)),
              ),
              const Divider(),
              for (final category in categories)
                ListTile(
                  leading: Icon(
                    Icons.circle,
                    size: 12,
                    color: Color(category.color),
                  ),
                  title: Text(category.name),
                  trailing: _categoryId == category.id
                      ? const Icon(Icons.check_rounded)
                      : null,
                  onTap: () => Navigator.of(
                    context,
                  ).pop((id: category.id, uncategorized: false)),
                ),
            ],
          ),
        );
      },
    );
    if (result == null || !mounted) return;
    setState(() {
      _categoryId = result.id;
      _uncategorizedOnly = result.uncategorized;
    });
  }

  void _clearFilters() {
    setState(() {
      _searchController.clear();
      _rangeStart = null;
      _rangeEndExclusive = null;
      _categoryId = null;
      _uncategorizedOnly = false;
    });
  }

  Future<void> _deleteExpense(ExpenseEntry expense) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete expense?'),
        content: Text(
          'Delete "${expense.description}" for ${formatAmount(expense.amount)}? '
          'This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await ref.read(expenseRepositoryProvider).delete(expense.id);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Expense deleted.')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete the expense: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final categories = ref.watch(categoriesProvider);
    final categoriesById = {
      for (final category in categories.valueOrNull ?? const <CategoryEntry>[])
        category.id: category,
    };
    final filter = _filter;
    final expenses = ref.watch(filteredExpensesProvider(filter));
    final categoryLabel = _uncategorizedOnly
        ? 'Uncategorized'
        : _categoryId == null
        ? 'Category'
        : (categoriesById[_categoryId]?.name ?? 'Category');

    return Scaffold(
      appBar: AppBar(title: const Text('History')),
      body: SafeArea(
        top: false,
        child: CenteredContent(
          child: ListView(
            padding: const EdgeInsets.only(top: 4, bottom: 120),
            children: [
              TextField(
                controller: _searchController,
                textInputAction: TextInputAction.search,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Search expenses',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _searchController.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          onPressed: () {
                            _searchController.clear();
                            setState(() {});
                          },
                          icon: const Icon(Icons.close_rounded),
                        ),
                ),
              ),
              const SizedBox(height: 10),
              if (!_hasCustomRange)
                MonthSwitcher(
                  month: _month,
                  onChanged: (value) => setState(() => _month = value),
                )
              else
                _DateRangeBanner(
                  start: _rangeStart!,
                  endInclusive: _rangeEndExclusive!.subtract(
                    const Duration(days: 1),
                  ),
                  onClear: () => setState(() {
                    _rangeStart = null;
                    _rangeEndExclusive = null;
                  }),
                ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  ActionChip(
                    avatar: const Icon(Icons.category_outlined, size: 17),
                    label: Text(categoryLabel),
                    onPressed: () => _pickCategory(
                      categories.valueOrNull ?? const <CategoryEntry>[],
                    ),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.date_range_outlined, size: 17),
                    label: Text(
                      _hasCustomRange
                          ? '${formatDate(_rangeStart!)} – '
                                '${formatDate(_rangeEndExclusive!.subtract(const Duration(days: 1)))}'
                          : 'Date range',
                    ),
                    onPressed: _pickRange,
                  ),
                  if (_hasAnyFilter)
                    ActionChip(
                      avatar: const Icon(
                        Icons.filter_alt_off_outlined,
                        size: 17,
                      ),
                      label: const Text('Clear'),
                      onPressed: _clearFilters,
                    ),
                ],
              ),
              const SizedBox(height: 16),
              expenses.when(
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 56),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, _) =>
                    Card(child: ErrorView(message: error.toString())),
                data: (items) {
                  if (items.isEmpty) {
                    return Card(
                      child: EmptyState(
                        icon: _hasAnyFilter
                            ? Icons.filter_alt_off_rounded
                            : Icons.receipt_long_outlined,
                        title: _hasAnyFilter
                            ? 'No matching expenses'
                            : 'No expenses yet',
                        message: _hasAnyFilter
                            ? 'Try a different search, category, or date range.'
                            : 'Expenses you add will appear here, grouped by day.',
                        action: _hasAnyFilter
                            ? TextButton(
                                onPressed: _clearFilters,
                                child: const Text('Clear filters'),
                              )
                            : FilledButton.icon(
                                onPressed: () =>
                                    context.push('/expense/new?mode=quick'),
                                icon: const Icon(Icons.add_rounded),
                                label: const Text('Add expense'),
                              ),
                      ),
                    );
                  }

                  final groups = groupExpensesByDate(items);
                  final total = totalExpenses(items);
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainerLowest,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: scheme.outlineVariant.withValues(alpha: 0.7),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 30,
                              height: 30,
                              decoration: BoxDecoration(
                                color: scheme.primaryContainer,
                                borderRadius: BorderRadius.circular(9),
                              ),
                              child: Icon(
                                Icons.receipt_long_outlined,
                                size: 17,
                                color: scheme.onPrimaryContainer,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                '${items.length} ${items.length == 1 ? 'expense' : 'expenses'}',
                                style: Theme.of(context).textTheme.labelLarge,
                              ),
                            ),
                            Text(
                              formatAmount(total),
                              style: Theme.of(context).textTheme.titleSmall
                                  ?.copyWith(
                                    color: scheme.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      for (var i = 0; i < groups.length; i++) ...[
                        if (i > 0) const SizedBox(height: 12),
                        ExpenseDayCard(
                          group: groups[i],
                          categoriesById: categoriesById,
                          onEdit: (expense) =>
                              context.push('/expense/${expense.id}/edit'),
                          onDelete: _deleteExpense,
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

class _DateRangeBanner extends StatelessWidget {
  const _DateRangeBanner({
    required this.start,
    required this.endInclusive,
    required this.onClear,
  });

  final DateTime start;
  final DateTime endInclusive;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.fromLTRB(14, 8, 4, 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(
            Icons.date_range_outlined,
            size: 19,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '${formatDate(start)}  –  ${formatDate(endInclusive)}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          IconButton(
            tooltip: 'Clear date range',
            onPressed: onClear,
            icon: const Icon(Icons.close_rounded, size: 20),
          ),
        ],
      ),
    );
  }
}
