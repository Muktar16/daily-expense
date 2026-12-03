/// Editable defaults created once when the database is first opened.
class DefaultCategorySeed {
  const DefaultCategorySeed(this.name, this.icon, this.color);

  final String name;
  final String icon;
  final int color;
}

const defaultCategorySeeds = <DefaultCategorySeed>[
  DefaultCategorySeed('Food & Groceries', 'restaurant', 0xFFEF6C00),
  DefaultCategorySeed('Transportation', 'directions_bus', 0xFF1565C0),
  DefaultCategorySeed('Family', 'family_restroom', 0xFF7B1FA2),
  DefaultCategorySeed('Medical', 'medical_services', 0xFFC62828),
  DefaultCategorySeed('Shopping', 'shopping_bag', 0xFFAD1457),
  DefaultCategorySeed('Bills & Utilities', 'receipt_long', 0xFF4527A0),
  DefaultCategorySeed('Gifts & Donations', 'card_giftcard', 0xFF2E7D32),
  DefaultCategorySeed('Debt & Repayment', 'account_balance', 0xFF6D4C41),
  DefaultCategorySeed('Personal', 'person', 0xFF00838F),
  DefaultCategorySeed('Others', 'category', 0xFF546E7A),
];
