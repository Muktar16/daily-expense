import 'package:material_ui/material_ui.dart';

import '../../features/categories/domain/category_entry.dart';
import '../../features/expenses/domain/expense_entry.dart';
import '../../features/expenses/domain/expense_summaries.dart';
import '../theme/category_visuals.dart';
import '../utils/date_utils.dart';
import '../utils/money_utils.dart';

class ExpenseDayCard extends StatelessWidget {
  const ExpenseDayCard({
    super.key,
    required this.group,
    required this.categoriesById,
    this.onEdit,
    this.onDelete,
  });

  final DailyExpenseGroup group;
  final Map<int, CategoryEntry> categoriesById;
  final ValueChanged<ExpenseEntry>? onEdit;
  final ValueChanged<ExpenseEntry>? onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 15, 16, 11),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        friendlyDateLabel(group.date),
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${group.count} ${group.count == 1 ? 'expense' : 'expenses'}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  formatAmount(group.total),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          Divider(
            height: 1,
            color: scheme.outlineVariant.withValues(alpha: 0.6),
          ),
          for (var i = 0; i < group.expenses.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                indent: 72,
                color: scheme.outlineVariant.withValues(alpha: 0.45),
              ),
            _ExpenseRow(
              expense: group.expenses[i],
              category: categoriesById[group.expenses[i].categoryId],
              onEdit: onEdit,
              onDelete: onDelete,
            ),
          ],
        ],
      ),
    );
  }
}

class _ExpenseRow extends StatelessWidget {
  const _ExpenseRow({
    required this.expense,
    required this.category,
    this.onEdit,
    this.onDelete,
  });

  final ExpenseEntry expense;
  final CategoryEntry? category;
  final ValueChanged<ExpenseEntry>? onEdit;
  final ValueChanged<ExpenseEntry>? onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final subtitle = category?.name ?? 'Uncategorized';
    final hasActions = onEdit != null || onDelete != null;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onEdit == null ? null : () => onEdit!(expense),
        child: Padding(
          padding: EdgeInsets.fromLTRB(16, 11, hasActions ? 4 : 16, 11),
          child: Row(
            children: [
              CategoryAvatarFromEntry(category: category, size: 40),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      expense.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    if (expense.note != null &&
                        expense.note!.trim().isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Icon(
                            Icons.notes_rounded,
                            size: 13,
                            color: scheme.onSurfaceVariant.withValues(
                              alpha: 0.8,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              expense.note!.trim(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                    fontStyle: FontStyle.italic,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Text(
                formatAmount(expense.amount),
                style: Theme.of(
                  context,
                ).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              if (!hasActions && onEdit != null)
                Padding(
                  padding: const EdgeInsets.only(left: 2),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.55),
                  ),
                ),
              if (hasActions)
                PopupMenuButton<String>(
                  tooltip: 'Expense actions',
                  onSelected: (value) {
                    if (value == 'edit') onEdit?.call(expense);
                    if (value == 'delete') onDelete?.call(expense);
                  },
                  itemBuilder: (context) => [
                    if (onEdit != null)
                      const PopupMenuItem(
                        value: 'edit',
                        child: ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(Icons.edit_outlined),
                          title: Text('Edit'),
                        ),
                      ),
                    if (onDelete != null)
                      const PopupMenuItem(
                        value: 'delete',
                        child: ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(Icons.delete_outline),
                          title: Text('Delete'),
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
