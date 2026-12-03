import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/money_utils.dart';
import '../../../core/widgets/category_selector.dart';
import '../../../core/widgets/centered_content.dart';
import '../../../core/widgets/error_view.dart';
import '../../categories/domain/category_entry.dart';
import '../domain/expense_entry.dart';
import '../domain/quick_expense_parser.dart';

enum ExpenseEntryMode { quick, form }

class AddExpenseScreen extends ConsumerStatefulWidget {
  const AddExpenseScreen({
    super.key,
    this.expenseId,
    this.initialDate,
    this.initialMode = ExpenseEntryMode.quick,
  });

  final int? expenseId;
  final DateTime? initialDate;
  final ExpenseEntryMode initialMode;

  @override
  ConsumerState<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends ConsumerState<AddExpenseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _quickController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  final _quickFocus = FocusNode();
  final _descriptionFocus = FocusNode();

  late DateTime _date;
  late ExpenseEntryMode _mode;
  int? _categoryId;
  bool _saving = false;
  bool _loading = false;
  String? _loadError;
  ExpenseEntry? _editingExpense;
  QuickParseResult? _parseResult;
  String? _lastParsedDescription;
  int? _lastParsedAmount;

  bool get _isEditing => widget.expenseId != null;

  @override
  void initState() {
    super.initState();
    _date = dateOnly(widget.initialDate ?? DateTime.now());
    _mode = _isEditing ? ExpenseEntryMode.form : widget.initialMode;
    if (_isEditing) {
      _loading = true;
      _loadExpense();
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _mode == ExpenseEntryMode.quick) {
          _quickFocus.requestFocus();
        }
      });
    }
  }

  @override
  void dispose() {
    _quickController.dispose();
    _descriptionController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    _quickFocus.dispose();
    _descriptionFocus.dispose();
    super.dispose();
  }

  Future<void> _loadExpense() async {
    try {
      final expense = await ref
          .read(expenseRepositoryProvider)
          .byId(widget.expenseId!);
      if (!mounted) return;
      if (expense == null) {
        setState(() {
          _loadError = 'This expense no longer exists.';
          _loading = false;
        });
        return;
      }
      setState(() {
        _editingExpense = expense;
        _descriptionController.text = expense.description;
        _amountController.text = expense.amount.toString();
        _noteController.text = expense.note ?? '';
        _categoryId = expense.categoryId;
        _date = dateOnly(expense.expenseDate);
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = 'Could not load this expense. $error';
        _loading = false;
      });
    }
  }

  void _onQuickChanged(String value) {
    final result = QuickExpenseParser.parse(value);
    setState(() {
      _parseResult = result;
      if (result.isValid) {
        if (result.description != _lastParsedDescription) {
          _lastParsedDescription = result.description;
          _descriptionController.text = result.description!;
        }
        if (result.amount != _lastParsedAmount) {
          _lastParsedAmount = result.amount;
          _amountController.text = result.amount.toString();
        }
      }
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
      helpText: 'Expense date',
    );
    if (picked != null && mounted) {
      setState(() => _date = dateOnly(picked));
    }
  }

  Future<void> _save({required bool stay}) async {
    if (_saving) return;
    FocusScope.of(context).unfocus();

    if (_mode == ExpenseEntryMode.quick && !_isEditing) {
      final parsed = QuickExpenseParser.parse(_quickController.text);
      if (!parsed.isValid) {
        _showMessage(parsed.error ?? 'Enter a valid expense.');
        _quickFocus.requestFocus();
        return;
      }
    } else {
      if (!(_formKey.currentState?.validate() ?? false)) return;
    }

    final description = _descriptionController.text.trim();
    final amount = int.tryParse(_amountController.text.trim());
    if (description.isEmpty) {
      _showMessage('Description is required.');
      return;
    }
    if (amount == null || amount <= 0) {
      _showMessage('Enter a valid amount greater than zero.');
      return;
    }

    setState(() => _saving = true);
    try {
      final repository = ref.read(expenseRepositoryProvider);
      if (_isEditing) {
        final existing = _editingExpense!;
        await repository.update(
          existing.copyWith(
            description: description,
            amount: amount,
            categoryId: _categoryId,
            clearCategory: _categoryId == null,
            expenseDate: _date,
            note: _noteController.text.trim().isEmpty
                ? null
                : _noteController.text.trim(),
            clearNote: _noteController.text.trim().isEmpty,
          ),
        );
      } else {
        await repository.create(
          description: description,
          amount: amount,
          expenseDate: _date,
          categoryId: _categoryId,
          note: _noteController.text,
        );
      }

      if (!mounted) return;
      if (!stay || _isEditing) {
        context.pop(true);
        return;
      }

      setState(() {
        _saving = false;
        _quickController.clear();
        _descriptionController.clear();
        _amountController.clear();
        _noteController.clear();
        _parseResult = null;
        _lastParsedDescription = null;
        _lastParsedAmount = null;
      });
      _showMessage(
        'Saved ${formatAmount(amount)}. Add another or tap Done.',
        action: SnackBarAction(
          label: 'Done',
          onPressed: () {
            if (mounted) context.pop(true);
          },
        ),
      );
      if (_mode == ExpenseEntryMode.quick) {
        _quickFocus.requestFocus();
      } else {
        _descriptionFocus.requestFocus();
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      _showMessage('Could not save the expense: $error');
    }
  }

  void _showMessage(String message, {SnackBarAction? action}) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(message), action: action));
  }

  Future<void> _deleteExpense() async {
    if (_editingExpense == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete expense?'),
        content: Text(
          'Delete "${_editingExpense!.description}" for '
          '${formatAmount(_editingExpense!.amount)}? This cannot be undone.',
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
      await ref.read(expenseRepositoryProvider).delete(_editingExpense!.id);
      if (mounted) context.pop(true);
    } catch (error) {
      _showMessage('Could not delete the expense: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(categoriesProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit expense' : 'Add expense'),
        actions: [
          if (_isEditing && !_loading)
            IconButton(
              tooltip: 'Delete expense',
              onPressed: _deleteExpense,
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
          ? Center(
              child: ErrorView(
                message: _loadError!,
                onRetry: () {
                  setState(() {
                    _loading = true;
                    _loadError = null;
                  });
                  _loadExpense();
                },
              ),
            )
          : GestureDetector(
              onTap: () => FocusScope.of(context).unfocus(),
              behavior: HitTestBehavior.opaque,
              child: SafeArea(
                top: false,
                child: CenteredContent(
                  child: ListView(
                    padding: const EdgeInsets.only(top: 8, bottom: 28),
                    children: [
                      if (!_isEditing)
                        _ModeSelector(
                          mode: _mode,
                          onChanged: (mode) {
                            setState(() => _mode = mode);
                            if (mode == ExpenseEntryMode.quick) {
                              _quickFocus.requestFocus();
                            } else {
                              _descriptionFocus.requestFocus();
                            }
                          },
                        ),
                      if (!_isEditing) const SizedBox(height: 18),
                      _DateSelector(date: _date, onTap: _pickDate),
                      const SizedBox(height: 16),
                      if (_mode == ExpenseEntryMode.quick && !_isEditing)
                        _buildQuickEntry(categories)
                      else
                        _buildForm(categories),
                    ],
                  ),
                ),
              ),
            ),
      bottomNavigationBar: _loading || _loadError != null
          ? null
          : _BottomActions(
              saving: _saving,
              editing: _isEditing,
              mode: _mode,
              onSave: () => _save(stay: false),
              onSaveAndAddAnother: () => _save(stay: true),
            ),
    );
  }

  Widget _buildQuickEntry(AsyncValue<List<CategoryEntry>> categories) {
    final scheme = Theme.of(context).colorScheme;
    final text = _quickController.text;
    final showError =
        text.trim().isNotEmpty &&
        _parseResult != null &&
        !_parseResult!.isValid;
    final parsed = _parseResult;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Quick entry', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(
          'Type a description and amount. Add multiple amounts with +.',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const Key('quickExpenseInput'),
          controller: _quickController,
          focusNode: _quickFocus,
          onChanged: _onQuickChanged,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _save(stay: true),
          decoration: InputDecoration(
            hintText: 'Nasta = 60',
            helperText: 'Examples:  Dinner = 75   ·   Gift = 500+1000',
            helperMaxLines: 2,
            errorText: showError ? _parseResult!.error : null,
            prefixIcon: const Icon(Icons.bolt_rounded),
            suffixIcon: text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Clear',
                    onPressed: () {
                      _quickController.clear();
                      _onQuickChanged('');
                      _quickFocus.requestFocus();
                    },
                    icon: const Icon(Icons.close),
                  ),
          ),
        ),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: parsed != null && parsed.isValid
              ? Padding(
                  key: ValueKey('${parsed.description}-${parsed.amount}'),
                  padding: const EdgeInsets.only(top: 16),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: scheme.primary.withValues(alpha: 0.32),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: scheme.primary.withValues(alpha: 0.06),
                          blurRadius: 18,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 26,
                              height: 26,
                              decoration: BoxDecoration(
                                color: scheme.primaryContainer,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.check_rounded,
                                size: 16,
                                color: scheme.onPrimaryContainer,
                              ),
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Text(
                                'Preview · ${formatAmount(parsed.amount!)}',
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Padding(
                          padding: const EdgeInsets.only(left: 35),
                          child: Text(
                            'Edit anything before saving.',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: scheme.onSurfaceVariant),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          key: const Key('quickDescription'),
                          controller: _descriptionController,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: const InputDecoration(
                            labelText: 'Description',
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          key: const Key('quickAmount'),
                          controller: _amountController,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: const InputDecoration(
                            labelText: 'Amount',
                            prefixText: '৳ ',
                          ),
                        ),
                        const SizedBox(height: 12),
                        categories.when(
                          data: (items) => CategorySelector(
                            categories: items,
                            value: _categoryId,
                            onChanged: (id) => setState(() => _categoryId = id),
                          ),
                          loading: () => const LinearProgressIndicator(),
                          error: (_, _) => const SizedBox.shrink(),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _noteController,
                          minLines: 1,
                          maxLines: 3,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: const InputDecoration(
                            labelText: 'Note (optional)',
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }

  Widget _buildForm(AsyncValue<List<CategoryEntry>> categories) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            key: const Key('expenseDescription'),
            controller: _descriptionController,
            focusNode: _descriptionFocus,
            textCapitalization: TextCapitalization.sentences,
            maxLength: 500,
            decoration: const InputDecoration(
              labelText: 'Description',
              hintText: 'What was it for?',
              counterText: '',
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Enter a description.';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),
          TextFormField(
            key: const Key('expenseAmount'),
            controller: _amountController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              labelText: 'Amount',
              hintText: '0',
              prefixText: '৳ ',
            ),
            validator: (value) {
              final amount = int.tryParse(value?.trim() ?? '');
              if (amount == null || amount <= 0) {
                return 'Enter an amount greater than zero.';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),
          categories.when(
            data: (items) => CategorySelector(
              categories: items,
              value: _categoryId,
              onChanged: (id) => setState(() => _categoryId = id),
            ),
            loading: () => const LinearProgressIndicator(),
            error: (_, _) => const SizedBox.shrink(),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _noteController,
            minLines: 1,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Note (optional)',
              hintText: 'Any extra detail',
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeSelector extends StatelessWidget {
  const _ModeSelector({required this.mode, required this.onChanged});

  final ExpenseEntryMode mode;
  final ValueChanged<ExpenseEntryMode> onChanged;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<ExpenseEntryMode>(
      segments: const [
        ButtonSegment(
          value: ExpenseEntryMode.quick,
          icon: Icon(Icons.bolt_rounded),
          label: Text('Quick'),
        ),
        ButtonSegment(
          value: ExpenseEntryMode.form,
          icon: Icon(Icons.edit_outlined),
          label: Text('Full form'),
        ),
      ],
      selected: {mode},
      showSelectedIcon: false,
      onSelectionChanged: (selection) => onChanged(selection.first),
    );
  }
}

class _DateSelector extends StatelessWidget {
  const _DateSelector({required this.date, required this.onTap});

  final DateTime date;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final relative = isToday(date)
        ? 'Today'
        : (isYesterday(date) ? 'Yesterday' : null);
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        alignment: Alignment.centerLeft,
        minimumSize: const Size(0, 58),
        padding: const EdgeInsets.symmetric(horizontal: 16),
      ),
      child: Row(
        children: [
          Icon(Icons.calendar_today_outlined, size: 19, color: scheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  formatDate(date),
                  style: Theme.of(
                    context,
                  ).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
                ),
                if (relative != null)
                  Text(
                    relative,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          Text(
            'Change',
            style: Theme.of(
              context,
            ).textTheme.labelMedium?.copyWith(color: scheme.primary),
          ),
        ],
      ),
    );
  }
}

class _BottomActions extends StatelessWidget {
  const _BottomActions({
    required this.saving,
    required this.editing,
    required this.mode,
    required this.onSave,
    required this.onSaveAndAddAnother,
  });

  final bool saving;
  final bool editing;
  final ExpenseEntryMode mode;
  final VoidCallback onSave;
  final VoidCallback onSaveAndAddAnother;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final quickMode = mode == ExpenseEntryMode.quick && !editing;
    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        border: Border(
          top: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5)),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.05),
            blurRadius: 18,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      key: const Key('saveExpenseButton'),
                      onPressed: saving
                          ? null
                          : (quickMode ? onSaveAndAddAnother : onSave),
                      icon: saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.check_rounded),
                      label: Text(
                        quickMode
                            ? 'Save & add another'
                            : (editing ? 'Save changes' : 'Save expense'),
                      ),
                    ),
                  ),
                  if (!editing && !quickMode) ...[
                    const SizedBox(height: 4),
                    TextButton(
                      key: const Key('saveAndAddAnotherButton'),
                      onPressed: saving ? null : onSaveAndAddAnother,
                      child: const Text('Save & add another'),
                    ),
                  ],
                  if (quickMode)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        'The selected date stays for your next entry.',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
