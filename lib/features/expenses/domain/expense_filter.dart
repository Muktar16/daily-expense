/// Immutable filter used by the History screen.
class ExpenseFilter {
  const ExpenseFilter({
    this.start,
    this.endExclusive,
    this.categoryId,
    this.uncategorizedOnly = false,
    this.search = '',
  });

  final DateTime? start;
  final DateTime? endExclusive;
  final int? categoryId;
  final bool uncategorizedOnly;
  final String search;

  bool get hasDateRange => start != null || endExclusive != null;
  bool get hasFilters =>
      hasDateRange ||
      categoryId != null ||
      uncategorizedOnly ||
      search.trim().isNotEmpty;

  ExpenseFilter copyWith({
    DateTime? start,
    DateTime? endExclusive,
    int? categoryId,
    bool? uncategorizedOnly,
    String? search,
    bool clearDateRange = false,
    bool clearCategory = false,
  }) {
    return ExpenseFilter(
      start: clearDateRange ? null : (start ?? this.start),
      endExclusive: clearDateRange ? null : (endExclusive ?? this.endExclusive),
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      uncategorizedOnly: clearCategory
          ? false
          : (uncategorizedOnly ?? this.uncategorizedOnly),
      search: search ?? this.search,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is ExpenseFilter &&
        other.start == start &&
        other.endExclusive == endExclusive &&
        other.categoryId == categoryId &&
        other.uncategorizedOnly == uncategorizedOnly &&
        other.search == search;
  }

  @override
  int get hashCode =>
      Object.hash(start, endExclusive, categoryId, uncategorizedOnly, search);
}
