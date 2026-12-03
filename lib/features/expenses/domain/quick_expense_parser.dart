/// Result of parsing a quick-entry expression such as `Nasta = 60`.
class QuickParseResult {
  const QuickParseResult._({this.description, this.amount, this.error});

  const QuickParseResult.valid({
    required String description,
    required int amount,
  }) : this._(description: description, amount: amount);

  const QuickParseResult.invalid(String error) : this._(error: error);

  final String? description;
  final int? amount;
  final String? error;

  bool get isValid => error == null && description != null && amount != null;
}

/// Parses `description = amount + amount + ...`.
///
/// Only positive whole-Taka values are accepted. Negative numbers, decimals,
/// malformed operators, and empty descriptions are rejected with a helpful
/// message so invalid data is never saved silently.
abstract final class QuickExpenseParser {
  static final RegExp _amountExpression = RegExp(r'^\d+(?:\s*\+\s*\d+)*$');

  static QuickParseResult parse(String input) {
    var text = input.trim();
    if (text.isEmpty) {
      return const QuickParseResult.invalid(
        'Type an expense like "Nasta = 60".',
      );
    }

    // Allow pasting a bullet from a notes app.
    text = text.replaceFirst(RegExp(r'^[-•]\s*'), '').trim();

    final equalsIndex = text.indexOf('=');
    final separatorIndex = equalsIndex >= 0 ? equalsIndex : text.indexOf(':');
    if (separatorIndex <= 0 || separatorIndex == text.length - 1) {
      return const QuickParseResult.invalid(
        'Use "description = amount", for example "Nasta = 60".',
      );
    }

    final description = text.substring(0, separatorIndex).trim();
    final expression = text.substring(separatorIndex + 1).trim();

    if (description.isEmpty) {
      return const QuickParseResult.invalid('Add a description.');
    }
    if (description.length > 500) {
      return const QuickParseResult.invalid(
        'Description must be 500 characters or fewer.',
      );
    }
    if (expression.isEmpty) {
      return const QuickParseResult.invalid('Add an amount.');
    }

    if (!_amountExpression.hasMatch(expression)) {
      if (expression.contains('-')) {
        return const QuickParseResult.invalid(
          'Negative amounts are not allowed. Use only positive amounts.',
        );
      }
      if (expression.contains('.')) {
        return const QuickParseResult.invalid(
          'Use whole Taka amounts joined with +, for example 60+20.',
        );
      }
      return const QuickParseResult.invalid(
        'Amounts can only contain whole numbers joined with +.',
      );
    }

    final parts = expression.split('+').map((part) => part.trim());
    var total = 0;
    for (final part in parts) {
      final value = int.tryParse(part);
      if (value == null || value <= 0) {
        return const QuickParseResult.invalid(
          'Every amount must be greater than zero.',
        );
      }
      total += value;
    }

    if (total <= 0) {
      return const QuickParseResult.invalid(
        'Every amount must be greater than zero.',
      );
    }

    return QuickParseResult.valid(description: description, amount: total);
  }
}
