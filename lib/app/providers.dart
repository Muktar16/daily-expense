import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/date_utils.dart';
import '../database/app_database.dart';
import '../features/backup/data/auto_backup_service.dart';
import '../features/backup/data/backup_service.dart';
import '../features/backup/data/local_backup_store.dart';
import '../features/categories/data/category_repository.dart';
import '../features/categories/domain/category_entry.dart';
import '../features/expenses/data/expense_repository.dart';
import '../features/expenses/domain/expense_entry.dart';
import '../features/expenses/domain/expense_filter.dart';
import '../features/settings/application/settings_controller.dart';
import '../features/settings/data/settings_repository.dart';
import '../features/settings/domain/app_settings.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  throw UnimplementedError('databaseProvider must be overridden in main().');
});

final expenseRepositoryProvider = Provider<ExpenseRepository>(
  (ref) => ExpenseRepository(ref.watch(databaseProvider)),
);

final categoryRepositoryProvider = Provider<CategoryRepository>(
  (ref) => CategoryRepository(ref.watch(databaseProvider)),
);

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SettingsRepository(ref.watch(databaseProvider)),
);

final backupServiceProvider = Provider<BackupService>(
  (ref) => BackupService(ref.watch(databaseProvider)),
);

/// Overridden in main with the instance that starts the startup restore and
/// the change watcher.
final autoBackupProvider = Provider<AutoBackupService>((ref) {
  return AutoBackupService(
    database: ref.watch(databaseProvider),
    backupService: ref.watch(backupServiceProvider),
    store: LocalBackupStore(),
  );
});

/// Replaced in main with settings loaded before the first frame to avoid a
/// theme flash. Tests can rely on the defaults.
final initialSettingsProvider = Provider<AppSettings>(
  (ref) => const AppSettings(),
);

final settingsControllerProvider =
    StateNotifierProvider<SettingsController, AppSettings>(
      (ref) => SettingsController(
        ref.watch(settingsRepositoryProvider),
        ref.watch(initialSettingsProvider),
      ),
    );

final categoriesProvider = StreamProvider<List<CategoryEntry>>(
  (ref) => ref.watch(categoryRepositoryProvider).watchAll(),
);

final dashboardMonthProvider = StateProvider<DateTime>(
  (ref) => monthStart(DateTime.now()),
);

final reportsMonthProvider = StateProvider<DateTime>(
  (ref) => monthStart(DateTime.now()),
);

final monthlyExpensesProvider = StreamProvider.autoDispose
    .family<List<ExpenseEntry>, DateTime>(
      (ref, month) => ref.watch(expenseRepositoryProvider).watchForMonth(month),
    );

final todayExpensesProvider = StreamProvider<List<ExpenseEntry>>(
  (ref) => ref.watch(expenseRepositoryProvider).watchForDate(today()),
);

final yesterdayExpensesProvider = StreamProvider<List<ExpenseEntry>>(
  (ref) => ref
      .watch(expenseRepositoryProvider)
      .watchForDate(DateTime.now().subtract(const Duration(days: 1))),
);

final filteredExpensesProvider = StreamProvider.autoDispose
    .family<List<ExpenseEntry>, ExpenseFilter>(
      (ref, filter) =>
          ref.watch(expenseRepositoryProvider).watchFiltered(filter),
    );
