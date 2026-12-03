import 'package:flutter/material.dart';

import '../utils/date_utils.dart';
import 'month_picker_dialog.dart';

class MonthSwitcher extends StatelessWidget {
  const MonthSwitcher({
    super.key,
    required this.month,
    required this.onChanged,
    this.showToday = true,
  });

  final DateTime month;
  final ValueChanged<DateTime> onChanged;
  final bool showToday;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isCurrentMonth = isSameMonth(month, DateTime.now());
    return Row(
      children: [
        IconButton(
          tooltip: 'Previous month',
          onPressed: () => onChanged(addMonths(month, -1)),
          icon: const Icon(Icons.chevron_left),
        ),
        Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () async {
              final selected = await showMonthPickerDialog(
                context,
                initialMonth: month,
              );
              if (selected != null) onChanged(selected);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    formatMonthYear(month),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  if (showToday && !isCurrentMonth)
                    Text(
                      'Tap to choose · back to this month',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: 'Next month',
          onPressed: () => onChanged(addMonths(month, 1)),
          icon: const Icon(Icons.chevron_right),
        ),
        if (showToday && !isCurrentMonth)
          TextButton(
            onPressed: () => onChanged(monthStart(DateTime.now())),
            child: const Text('Today'),
          ),
      ],
    );
  }
}
