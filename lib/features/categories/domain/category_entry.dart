/// A user-editable expense category.
class CategoryEntry {
  const CategoryEntry({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    required this.isDefault,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String name;

  /// Stable icon key (for example `restaurant`) mapped to a Material icon in
  /// the presentation layer.
  final String icon;

  /// ARGB color value.
  final int color;
  final bool isDefault;
  final DateTime createdAt;
  final DateTime updatedAt;

  CategoryEntry copyWith({
    int? id,
    String? name,
    String? icon,
    int? color,
    bool? isDefault,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return CategoryEntry(
      id: id ?? this.id,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      color: color ?? this.color,
      isDefault: isDefault ?? this.isDefault,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
