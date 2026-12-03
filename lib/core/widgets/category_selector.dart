import 'package:material_ui/material_ui.dart';

import '../../features/categories/domain/category_entry.dart';
import '../theme/category_visuals.dart';

class CategorySelector extends StatelessWidget {
  const CategorySelector({
    super.key,
    required this.categories,
    required this.value,
    required this.onChanged,
    this.label = 'Category (optional)',
  });

  final List<CategoryEntry> categories;
  final int? value;
  final ValueChanged<int?> onChanged;
  final String label;

  @override
  Widget build(BuildContext context) {
    final selected = categories.where((category) => category.id == value);
    final category = selected.isEmpty ? null : selected.first;
    const uncategorizedValue = 0;
    final dropdownValue = category?.id ?? uncategorizedValue;

    return InputDecorator(
      decoration: InputDecoration(labelText: label),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          key: const Key('categorySelector'),
          value: dropdownValue,
          isExpanded: true,
          isDense: true,
          borderRadius: BorderRadius.circular(16),
          items: [
            const DropdownMenuItem<int>(
              value: uncategorizedValue,
              child: Row(
                children: [
                  Icon(Icons.remove_circle_outline, size: 20),
                  SizedBox(width: 10),
                  Text('No category'),
                ],
              ),
            ),
            for (final category in categories)
              DropdownMenuItem<int>(
                value: category.id,
                child: Row(
                  children: [
                    CategoryAvatar(
                      icon: category.icon,
                      color: category.color,
                      size: 26,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        category.name,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
          ],
          onChanged: (value) {
            onChanged(value == uncategorizedValue ? null : value);
          },
        ),
      ),
    );
  }
}
