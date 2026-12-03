/// A single expense exposed to the presentation layer.
class ExpenseEntry {
  const ExpenseEntry({
    required this.id,
    required this.description,
    required this.amount,
    required this.expenseDate,
    required this.createdAt,
    required this.updatedAt,
    this.categoryId,
    this.note,
  });

  final int id;
  final String description;
  final int amount;
  final int? categoryId;
  final DateTime expenseDate;
  final String? note;
  final DateTime createdAt;
  final DateTime updatedAt;

  ExpenseEntry copyWith({
    int? id,
    String? description,
    int? amount,
    int? categoryId,
    bool clearCategory = false,
    DateTime? expenseDate,
    String? note,
    bool clearNote = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ExpenseEntry(
      id: id ?? this.id,
      description: description ?? this.description,
      amount: amount ?? this.amount,
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      expenseDate: expenseDate ?? this.expenseDate,
      note: clearNote ? null : (note ?? this.note),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
