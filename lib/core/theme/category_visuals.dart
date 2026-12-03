import 'package:material_ui/material_ui.dart';

import '../../features/categories/domain/category_entry.dart';

const categoryIconKeys = <String>[
  'restaurant',
  'directions_bus',
  'family_restroom',
  'medical_services',
  'shopping_bag',
  'receipt_long',
  'card_giftcard',
  'account_balance',
  'person',
  'category',
  'local_cafe',
  'home',
  'school',
  'sports_esports',
  'pets',
  'phone_android',
  'work',
  'flight',
  'fitness_center',
  'celebration',
];

const categoryColorPalette = <int>[
  0xFFEF6C00,
  0xFF1565C0,
  0xFF7B1FA2,
  0xFFC62828,
  0xFFAD1457,
  0xFF4527A0,
  0xFF2E7D32,
  0xFF6D4C41,
  0xFF00838F,
  0xFF546E7A,
  0xFF37474F,
  0xFFD84315,
];

const _icons = <String, IconData>{
  'restaurant': Icons.restaurant,
  'directions_bus': Icons.directions_bus,
  'family_restroom': Icons.family_restroom,
  'medical_services': Icons.medical_services,
  'shopping_bag': Icons.shopping_bag,
  'receipt_long': Icons.receipt_long,
  'card_giftcard': Icons.card_giftcard,
  'account_balance': Icons.account_balance,
  'person': Icons.person,
  'category': Icons.category,
  'local_cafe': Icons.local_cafe,
  'home': Icons.home,
  'school': Icons.school,
  'sports_esports': Icons.sports_esports,
  'pets': Icons.pets,
  'phone_android': Icons.phone_android,
  'work': Icons.work,
  'flight': Icons.flight,
  'fitness_center': Icons.fitness_center,
  'celebration': Icons.celebration,
};

IconData categoryIcon(String key) => _icons[key] ?? Icons.category;

class CategoryAvatar extends StatelessWidget {
  const CategoryAvatar({
    super.key,
    required this.icon,
    required this.color,
    this.size = 42,
  });

  final String icon;
  final int color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final categoryColor = Color(color);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: categoryColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(size * 0.34),
      ),
      alignment: Alignment.center,
      child: Icon(categoryIcon(icon), size: size * 0.5, color: categoryColor),
    );
  }
}

class CategoryAvatarFromEntry extends StatelessWidget {
  const CategoryAvatarFromEntry({super.key, this.category, this.size = 42});

  final CategoryEntry? category;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (category == null) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: Theme.of(
            context,
          ).colorScheme.onSurfaceVariant.withValues(alpha: 0.09),
          borderRadius: BorderRadius.circular(size * 0.34),
        ),
        alignment: Alignment.center,
        child: Icon(
          Icons.receipt_outlined,
          size: size * 0.5,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      );
    }
    return CategoryAvatar(
      icon: category!.icon,
      color: category!.color,
      size: size,
    );
  }
}
