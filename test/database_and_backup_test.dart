import 'package:daily_expense/core/utils/date_utils.dart';
import 'package:daily_expense/database/app_database.dart';
import 'package:daily_expense/features/backup/data/backup_service.dart';
import 'package:daily_expense/features/categories/data/category_repository.dart';
import 'package:daily_expense/features/expenses/data/expense_repository.dart';
import 'package:daily_expense/features/expenses/domain/expense_filter.dart';
import 'package:daily_expense/features/settings/data/settings_repository.dart';
import 'package:daily_expense/features/settings/domain/app_settings.dart';
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late ExpenseRepository expenses;
  late CategoryRepository categories;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    await db.select(db.categories).get();
    expenses = ExpenseRepository(db);
    categories = CategoryRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('database defaults', () {
    test('seeds the ten editable default categories', () async {
      final items = await categories.getAll();
      expect(items, hasLength(10));
      expect(
        items.map((category) => category.name),
        containsAll([
          'Food & Groceries',
          'Transportation',
          'Medical',
          'Others',
        ]),
      );
      expect(items.every((category) => category.isDefault), isTrue);
    });

    test('loads and persists settings', () async {
      final settings = SettingsRepository(db);
      final initial = await settings.load();
      expect(initial.themeMode, ThemeMode.system);
      expect(initial.currency, 'BDT');

      await settings.save(initial.copyWith(themeMode: ThemeMode.dark));
      expect((await settings.load()).themeMode, ThemeMode.dark);
    });
  });

  group('expense CRUD', () {
    test('creates, reads, updates, and deletes an expense', () async {
      final food = (await categories.getAll()).first;
      final id = await expenses.create(
        description: '  Nasta  ',
        amount: 60,
        expenseDate: DateTime(2026, 12, 3, 17, 45),
        categoryId: food.id,
        note: '  office  ',
      );

      final created = await expenses.byId(id);
      expect(created, isNotNull);
      expect(created!.description, 'Nasta');
      expect(created.amount, 60);
      expect(created.expenseDate, DateTime(2026, 12, 3));
      expect(created.categoryId, food.id);
      expect(created.note, 'office');

      await expenses.update(
        created.copyWith(
          description: 'Lunch',
          amount: 80,
          categoryId: null,
          clearCategory: true,
          note: null,
          clearNote: true,
        ),
      );
      final updated = await expenses.byId(id);
      expect(updated!.description, 'Lunch');
      expect(updated.amount, 80);
      expect(updated.categoryId, isNull);
      expect(updated.note, isNull);

      await expenses.delete(id);
      expect(await expenses.byId(id), isNull);
    });

    test('deleting a category leaves expenses uncategorized', () async {
      final temporaryId = await categories.create(
        name: 'Temporary',
        icon: 'category',
        color: 0xFF123456,
      );
      final expenseId = await expenses.create(
        description: 'Test',
        amount: 20,
        expenseDate: DateTime(2026, 12, 3),
        categoryId: temporaryId,
      );
      await categories.delete(temporaryId);
      expect((await expenses.byId(expenseId))!.categoryId, isNull);
    });
  });

  group('filtering and aggregation', () {
    setUp(() async {
      final food = (await categories.getAll()).firstWhere(
        (category) => category.name == 'Food & Groceries',
      );
      final transport = (await categories.getAll()).firstWhere(
        (category) => category.name == 'Transportation',
      );
      await expenses.create(
        description: 'Nasta',
        amount: 60,
        expenseDate: DateTime(2026, 12, 3, 8),
        categoryId: food.id,
      );
      await expenses.create(
        description: 'Auto',
        amount: 40,
        expenseDate: DateTime(2026, 12, 3, 18),
        categoryId: transport.id,
      );
      await expenses.create(
        description: 'Dinner',
        amount: 75,
        expenseDate: DateTime(2026, 12, 2, 21),
      );
      await expenses.create(
        description: 'Old expense',
        amount: 500,
        expenseDate: DateTime(2026, 11, 30),
      );
    });

    test('filters by day, category, search, and uncategorized', () async {
      final dayItems = await expenses.watchForDate(DateTime(2026, 12, 3)).first;
      expect(dayItems, hasLength(2));

      final searchItems = await expenses
          .watchFiltered(const ExpenseFilter(search: 'din'))
          .first;
      expect(searchItems, hasLength(1));
      expect(searchItems.single.description, 'Dinner');

      final foodId = (await categories.getAll())
          .firstWhere((category) => category.name == 'Food & Groceries')
          .id;
      final categoryItems = await expenses
          .watchFiltered(ExpenseFilter(categoryId: foodId))
          .first;
      expect(categoryItems, hasLength(1));
      expect(categoryItems.single.description, 'Nasta');

      final uncategorized = await expenses
          .watchFiltered(const ExpenseFilter(uncategorizedOnly: true))
          .first;
      expect(uncategorized, hasLength(2));
    });

    test(
      'calculates monthly totals, daily totals, and category totals',
      () async {
        final month = DateTime(2026, 12);
        final aggregate = await expenses.monthlyTotal(month);
        expect(aggregate.total, 175);
        expect(aggregate.count, 3);

        final daily = await expenses.dailyTotals(month);
        expect(daily, hasLength(2));
        expect(
          daily
              .firstWhere((day) => isSameDay(day.day, DateTime(2026, 12, 3)))
              .total,
          100,
        );

        final categoryTotals = await db.categoryTotals(
          monthStart(month),
          monthEndExclusive(month),
        );
        expect(categoryTotals.fold<int>(0, (sum, row) => sum + row.total), 175);
        expect(
          categoryTotals.any(
            (row) => row.categoryId == null && row.total == 75,
          ),
          isTrue,
        );
      },
    );
  });

  group('backup and restore', () {
    late AppDatabase sourceDb;
    late String backupJson;

    setUp(() async {
      sourceDb = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(sourceDb.close);
      await sourceDb.select(sourceDb.categories).get();
      final sourceCategories = CategoryRepository(sourceDb);
      final sourceExpenses = ExpenseRepository(sourceDb);
      final customCategoryId = await sourceCategories.create(
        name: 'Subscriptions',
        icon: 'phone_android',
        color: 0xFF00838F,
      );
      await sourceExpenses.create(
        description: 'Internet bill',
        amount: 1200,
        expenseDate: DateTime(2026, 12, 1),
        categoryId: customCategoryId,
        note: 'Monthly',
      );
      await sourceExpenses.create(
        description: 'Tea',
        amount: 20,
        expenseDate: DateTime(2026, 12, 2),
      );
      await SettingsRepository(
        sourceDb,
      ).save(const AppSettings(themeMode: ThemeMode.dark));
      backupJson = await BackupService(sourceDb).exportJson();
    });

    test('exports readable JSON and can inspect it', () async {
      expect(backupJson, contains('"format": "daily_expense_backup"'));
      expect(backupJson, contains('Internet bill'));
      final preview = await BackupService(db).inspect(backupJson);
      expect(preview.expenseCount, 2);
      expect(preview.categoryCount, 11);
      expect(preview.exportedAt, isNotNull);
    });

    test('merges a backup and skips duplicates on a second import', () async {
      final service = BackupService(db);
      final first = await service.restore(
        backupJson,
        mode: BackupRestoreMode.merge,
      );
      expect(first.importedExpenses, 2);
      expect(first.importedCategories, 1);
      expect(first.skippedExpenses, 0);
      expect(first.settingsRestored, isFalse);

      final all = await db.allExpenses();
      expect(all, hasLength(2));

      final second = await service.restore(
        backupJson,
        mode: BackupRestoreMode.merge,
      );
      expect(second.importedExpenses, 0);
      expect(second.skippedExpenses, 2);
      expect(await db.allExpenses(), hasLength(2));
    });

    test('replaces all data and restores settings', () async {
      await expenses.create(
        description: 'Local only',
        amount: 99,
        expenseDate: DateTime(2026, 12, 3),
      );
      await SettingsRepository(
        db,
      ).save(const AppSettings(themeMode: ThemeMode.light));

      final result = await BackupService(
        db,
      ).restore(backupJson, mode: BackupRestoreMode.replace);
      expect(result.importedExpenses, 2);
      expect(result.settingsRestored, isTrue);

      final all = await db.allExpenses();
      expect(all, hasLength(2));
      expect(all.any((row) => row.description == 'Local only'), isFalse);
      expect((await db.allCategories()), hasLength(11));
      expect((await SettingsRepository(db).load()).themeMode, ThemeMode.dark);
    });

    test('rejects invalid backups before modifying the database', () async {
      await expenses.create(
        description: 'Keep me',
        amount: 10,
        expenseDate: DateTime(2026, 12, 3),
      );
      final before = (await db.allExpenses()).length;

      expect(
        () => BackupService(
          db,
        ).restore('{"format":"other"}', mode: BackupRestoreMode.replace),
        throwsA(isA<BackupException>()),
      );

      final invalidAmount = backupJson.replaceFirst(
        '"amount": 1200',
        '"amount": -1200',
      );
      expect(
        () => BackupService(
          db,
        ).restore(invalidAmount, mode: BackupRestoreMode.replace),
        throwsA(isA<BackupException>()),
      );

      expect((await db.allExpenses()).length, before);
      expect((await db.allExpenses()).single.description, 'Keep me');
    });

    test('exports CSV with escaped data', () async {
      final csv = await BackupService(sourceDb).exportCsv();
      expect(csv, startsWith('\uFEFFdate,description,amount_bdt'));
      expect(csv, contains('Internet bill'));
      expect(csv, contains('Subscriptions'));
    });
  });
}
