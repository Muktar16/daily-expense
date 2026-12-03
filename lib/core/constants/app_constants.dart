/// Application-wide constants.
abstract final class AppConstants {
  static const appName = 'Daily Expense';
  static const packageName = 'com.muktar.dailyexpense';
  static const currencyCode = 'BDT';
  static const currencySymbol = '৳';
  static const databaseName = 'daily_expense.sqlite';
  static const backupFormat = 'daily_expense_backup';
  static const backupVersion = 1;
  static const appVersion = '1.0.0';

  /// The app is designed for this market. Dates are still stored with the
  /// device's local timezone so date pickers and device clocks stay consistent.
  static const timezone = 'Asia/Dhaka';
}
