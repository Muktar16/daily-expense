import 'package:intl/intl.dart';

/// Date-only helpers. Expense dates are always normalized to local midnight so
/// grouping and range queries never depend on the time of day.
DateTime dateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

DateTime today() => dateOnly(DateTime.now());

DateTime monthStart(DateTime value) => DateTime(value.year, value.month);

DateTime monthEndExclusive(DateTime value) =>
    DateTime(value.year, value.month + 1);

DateTime addMonths(DateTime value, int months) =>
    DateTime(value.year, value.month + months);

int daysInMonth(DateTime value) => DateTime(value.year, value.month + 1, 0).day;

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

bool isSameMonth(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month;

bool isToday(DateTime value) => isSameDay(value, DateTime.now());

bool isYesterday(DateTime value) {
  final yesterday = DateTime.now().subtract(const Duration(days: 1));
  return isSameDay(value, yesterday);
}

String formatDate(DateTime value) => DateFormat('dd MMM yyyy').format(value);

String formatDayAndDate(DateTime value) =>
    DateFormat('EEEE, dd MMM yyyy').format(value);

String formatMonthYear(DateTime value) => DateFormat('MMMM yyyy').format(value);

String formatMonthShort(DateTime value) => DateFormat('MMM yyyy').format(value);

String formatWeekday(DateTime value) => DateFormat('EEEE').format(value);

String friendlyDateLabel(DateTime value) {
  if (isToday(value)) return 'Today';
  if (isYesterday(value)) return 'Yesterday';
  return formatDayAndDate(value);
}

/// Parses a stored ISO date and normalizes malformed dates into local dates.
DateTime parseStoredDate(Object? value) {
  if (value is DateTime) return dateOnly(value);
  if (value is int) {
    return dateOnly(DateTime.fromMillisecondsSinceEpoch(value));
  }
  final parsed = DateTime.tryParse(value?.toString() ?? '');
  if (parsed == null) {
    throw const FormatException('Invalid date');
  }
  return dateOnly(parsed);
}
