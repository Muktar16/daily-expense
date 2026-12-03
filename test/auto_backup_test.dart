import 'package:daily_expense/database/app_database.dart';
import 'package:daily_expense/features/backup/data/auto_backup_service.dart';
import 'package:daily_expense/features/backup/data/backup_service.dart';
import 'package:daily_expense/features/backup/data/local_backup_store.dart';
import 'package:daily_expense/features/expenses/data/expense_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeBackupStore extends LocalBackupStore {
  String? content;
  bool supported = true;
  bool granted = true;

  @override
  Future<bool> isSupported() async => supported;

  @override
  Future<bool> hasReadPermission() async => granted;

  @override
  Future<bool> requestReadPermission() async {
    granted = true;
    return true;
  }

  @override
  Future<bool> ensureReadPermission() async => granted;

  @override
  Future<bool> write(String json) async {
    content = json;
    return true;
  }

  @override
  Future<String?> read() async => content;

  @override
  Future<bool> delete() async {
    content = null;
    return true;
  }
}

void main() {
  late AppDatabase db;
  late AppDatabase freshDb;
  late FakeBackupStore store;
  late AutoBackupService service;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    freshDb = AppDatabase.forTesting(NativeDatabase.memory());
    store = FakeBackupStore();
    final backup = BackupService(db);
    service = AutoBackupService(
      database: db,
      backupService: backup,
      store: store,
    );
    await db.select(db.categories).get();
  });

  tearDown(() async {
    service.dispose();
    await db.close();
    await freshDb.close();
  });

  test(
    'sync writes a local snapshot that restores into a fresh database',
    () async {
      final expenses = ExpenseRepository(db);
      await expenses.create(
        description: 'Nasta',
        amount: 60,
        expenseDate: DateTime(2026, 12, 3),
        note: 'Tea and bread',
      );

      expect(await service.syncNow(), isTrue);
      expect(store.content, contains('"format": "daily_expense_backup"'));
      expect(store.content, contains('Nasta'));

      final restored = AutoBackupService(
        database: freshDb,
        backupService: BackupService(freshDb),
        store: store,
      );
      await restored.restoreOnFreshInstall();

      final rows = await freshDb.allExpenses();
      expect(rows, hasLength(1));
      expect(rows.single.description, 'Nasta');
      expect(rows.single.amount, 60);
      expect(
        (await freshDb.readSettings())[AutoBackupService.initializedSetting],
        '1',
      );
    },
  );

  test(
    'a marker prevents restoring over an intentionally emptied list',
    () async {
      await db.writeSetting(AutoBackupService.initializedSetting, '1');
      store.content = '{"format":"daily_expense_backup"}';

      await service.restoreOnFreshInstall();

      expect(store.content, '{"format":"daily_expense_backup"}');
    },
  );

  test('a fresh install asks for access before restoring', () async {
    final source = ExpenseRepository(freshDb);
    await source.create(
      description: 'Bus fare',
      amount: 25,
      expenseDate: DateTime(2026, 12, 2),
    );
    store.content = await BackupService(freshDb).exportJson();
    store.granted = false;

    final outcome = await service.restoreOnFreshInstall();
    expect(outcome, AutoRestoreOutcome.needsPermission);
    expect(
      (await db.readSettings())[AutoBackupService.initializedSetting],
      isNull,
    );

    final granted = await service.grantAccessAndRestore();
    expect(granted, AutoRestoreOutcome.restored);
    final rows = await db.allExpenses();
    expect(rows, hasLength(1));
    expect(rows.single.description, 'Bus fare');
  });

  test(
    'declining access starts fresh without touching the old snapshot',
    () async {
      store.granted = false;
      store.content =
          '{"format":"daily_expense_backup","expenses":[{"amount":1}]}';

      await service.startFresh();

      expect(
        (await db.readSettings())[AutoBackupService.initializedSetting],
        '1',
      );
      expect(store.content, contains('"amount":1'));
    },
  );

  test('deleting the snapshot suspends further writes', () async {
    await service.syncNow();
    expect(await service.deleteSnapshot(), isTrue);
    expect(store.content, isNull);

    final expenses = ExpenseRepository(db);
    await expenses.create(
      description: 'Dinner',
      amount: 100,
      expenseDate: DateTime(2026, 12, 3),
    );

    expect(await service.syncNow(), isFalse);
    expect(store.content, isNull);
  });
}
