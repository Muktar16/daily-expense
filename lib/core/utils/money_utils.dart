import 'package:intl/intl.dart';

import '../constants/app_constants.dart';

final NumberFormat _amountFormat = NumberFormat.decimalPattern('en_US');

/// Formats a whole-Taka amount, e.g. `৳ 1,500`.
String formatAmount(int amount) =>
    '${AppConstants.currencySymbol} ${_amountFormat.format(amount)}';

/// Formats a signed difference, e.g. `+৳ 1,500` or `-৳ 500`.
String formatSignedAmount(int amount) {
  final sign = amount >= 0 ? '+' : '-';
  return '$sign${AppConstants.currencySymbol} ${_amountFormat.format(amount.abs())}';
}

/// Formats a percentage with at most one decimal place.
String formatPercent(double percent) {
  if (percent == 0) return '0%';
  if (percent == percent.roundToDouble()) return '${percent.round()}%';
  return '${percent.toStringAsFixed(1)}%';
}
