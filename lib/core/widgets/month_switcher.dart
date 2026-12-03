import 'package:material_ui/material_ui.dart';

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
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: 0.7),
            ),
          ),
          child: Row(
            children: [
              IconButton(
                tooltip: 'Previous month',
                onPressed: () => onChanged(addMonths(month, -1)),
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(
                  width: 40,
                  height: 42,
                ),
                iconSize: 22,
                icon: const Icon(Icons.chevron_left_rounded),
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
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.calendar_month_outlined,
                          size: 16,
                          color: scheme.primary,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            formatMonthYear(month),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium,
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
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(
                  width: 40,
                  height: 42,
                ),
                iconSize: 22,
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
        ),
        if (showToday && !isCurrentMonth)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: TextButton.icon(
              onPressed: () => onChanged(monthStart(DateTime.now())),
              icon: const Icon(Icons.today_rounded, size: 17),
              label: const Text('Back to today'),
            ),
          ),
      ],
    );
  }
}
