import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/date_utils.dart';
import '../../../database/app_database.dart';

enum BackupRestoreMode { merge, replace }

class BackupException implements Exception {
  const BackupException(this.message);

  final String message;

  @override
  String toString() => message;
}

class BackupPreview {
  const BackupPreview({
    required this.expenseCount,
    required this.categoryCount,
    required this.exportedAt,
  });

  final int expenseCount;
  final int categoryCount;
  final DateTime? exportedAt;
}

class RestoreResult {
  const RestoreResult({
    required this.importedExpenses,
    required this.skippedExpenses,
    required this.importedCategories,
    required this.settingsRestored,
    required this.mode,
  });

  final int importedExpenses;
  final int skippedExpenses;
  final int importedCategories;
  final bool settingsRestored;
  final BackupRestoreMode mode;
}

class BackupService {
  BackupService(this._db);

  final AppDatabase _db;

  // ---------------------------------------------------------------------------
  // Export
  // ---------------------------------------------------------------------------

  Future<String> exportJson() async {
    final snapshot = await _db.transaction(() async {
      final categories = await _db.allCategories();
      final expenses = await _db.allExpenses();
      final settings = await _db.readSettings();
      return _BackupFile(
        exportedAt: DateTime.now(),
        categories: categories
            .map(
              (row) => _BackupCategory(
                id: row.id,
                name: row.name,
                icon: row.icon,
                color: row.color,
                isDefault: row.isDefault,
                createdAt: row.createdAt,
                updatedAt: row.updatedAt,
              ),
            )
            .toList(),
        expenses: expenses
            .map(
              (row) => _BackupExpense(
                id: row.id,
                description: row.description,
                amount: row.amount,
                categoryId: row.categoryId,
                expenseDate: dateOnly(row.expenseDate),
                note: row.note,
                createdAt: row.createdAt,
                updatedAt: row.updatedAt,
              ),
            )
            .toList(),
        settings: settings,
      );
    });

    return const JsonEncoder.withIndent('  ').convert(snapshot.toJson());
  }

  Future<String> exportCsv() async {
    final rows = await _db.allExpenses();
    final categories = {
      for (final category in await _db.allCategories())
        category.id: category.name,
    };
    final buffer = StringBuffer('\uFEFF');
    buffer.writeln('date,description,amount_bdt,category,note,created_at');
    for (final row in rows) {
      buffer.writeln(
        [
          DateFormat('yyyy-MM-dd').format(row.expenseDate),
          row.description,
          row.amount.toString(),
          categories[row.categoryId] ?? '',
          row.note ?? '',
          row.createdAt.toIso8601String(),
        ].map(_csvEscape).join(','),
      );
    }
    return buffer.toString();
  }

  /// Writes a shareable file into the temporary directory.
  Future<File> writeShareableFile({
    required String contents,
    required String extension,
  }) async {
    final directory = await getTemporaryDirectory();
    final stamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final file = File(
      p.join(directory.path, 'daily_expense_$stamp.$extension'),
    );
    await file.writeAsString(contents, flush: true);
    return file;
  }

  // ---------------------------------------------------------------------------
  // Import
  // ---------------------------------------------------------------------------

  Future<BackupPreview> inspect(String contents) async {
    final parsed = _parse(contents);
    return BackupPreview(
      expenseCount: parsed.expenses.length,
      categoryCount: parsed.categories.length,
      exportedAt: parsed.exportedAt,
    );
  }

  Future<RestoreResult> restore(
    String contents, {
    required BackupRestoreMode mode,
  }) async {
    // Validation always completes before a single database write.
    final backup = _parse(contents);

    if (mode == BackupRestoreMode.replace) {
      return _replace(backup);
    }
    return _merge(backup);
  }

  Future<RestoreResult> _merge(_BackupFile backup) async {
    final existingCategories = await _db.allCategories();
    final existingExpenses = await _db.allExpenses();
    final categoriesByName = {
      for (final category in existingCategories)
        category.name.toLowerCase(): category,
    };
    final categoriesById = {
      for (final category in existingCategories) category.id: category,
    };
    final backupCategoryNames = {
      for (final category in backup.categories)
        category.id: category.name.toLowerCase(),
    };

    var importedCategories = 0;
    final categoryIdMap = <int, int>{};

    for (final category in backup.categories) {
      final existing = categoriesByName[category.name.toLowerCase()];
      if (existing != null) {
        categoryIdMap[category.id] = existing.id;
        continue;
      }
      final now = DateTime.now();
      final companion = CategoriesCompanion.insert(
        name: category.name,
        icon: category.icon,
        color: category.color,
        isDefault: Value(category.isDefault),
        createdAt: category.createdAt ?? now,
        updatedAt: now,
      );
      final id = await _db.insertCategory(companion);
      categoriesByName[category.name.toLowerCase()] = CategoryRow(
        id: id,
        name: category.name,
        icon: category.icon,
        color: category.color,
        isDefault: category.isDefault,
        createdAt: category.createdAt ?? now,
        updatedAt: now,
      );
      categoryIdMap[category.id] = id;
      importedCategories++;
    }

    String fingerprint({
      required String description,
      required int amount,
      required DateTime date,
      required String? note,
      required String? categoryName,
      required DateTime createdAt,
    }) {
      return [
        description.trim().toLowerCase(),
        amount,
        DateFormat('yyyy-MM-dd').format(date),
        (categoryName ?? '').trim().toLowerCase(),
        (note ?? '').trim().toLowerCase(),
        createdAt.toIso8601String(),
      ].join('|');
    }

    final existingFingerprints = {
      for (final expense in existingExpenses)
        fingerprint(
          description: expense.description,
          amount: expense.amount,
          date: expense.expenseDate,
          note: expense.note,
          categoryName: categoriesById[expense.categoryId]?.name,
          createdAt: expense.createdAt,
        ),
    };

    var skipped = 0;
    final newExpenses = <ExpensesCompanion>[];
    for (final expense in backup.expenses) {
      final categoryName = expense.categoryId == null
          ? null
          : backupCategoryNames[expense.categoryId];
      final print = fingerprint(
        description: expense.description,
        amount: expense.amount,
        date: expense.expenseDate!,
        note: expense.note,
        categoryName: categoryName,
        createdAt: expense.createdAt!,
      );
      if (existingFingerprints.contains(print)) {
        skipped++;
        continue;
      }
      existingFingerprints.add(print);
      final categoryId = expense.categoryId == null
          ? null
          : categoryIdMap[expense.categoryId];
      newExpenses.add(
        ExpensesCompanion.insert(
          description: expense.description,
          amount: expense.amount,
          expenseDate: dateOnly(expense.expenseDate!),
          createdAt: expense.createdAt!,
          updatedAt: expense.updatedAt ?? DateTime.now(),
          categoryId: Value(categoryId),
          note: Value(expense.note),
        ),
      );
    }

    if (newExpenses.isNotEmpty) {
      await _db.insertExpenses(newExpenses);
    }

    return RestoreResult(
      importedExpenses: newExpenses.length,
      skippedExpenses: skipped,
      importedCategories: importedCategories,
      settingsRestored: false,
      mode: BackupRestoreMode.merge,
    );
  }

  Future<RestoreResult> _replace(_BackupFile backup) async {
    final categoryCompanions = <CategoriesCompanion>[];
    for (final category in backup.categories) {
      categoryCompanions.add(
        CategoriesCompanion.insert(
          id: Value(category.id),
          name: category.name,
          icon: category.icon,
          color: category.color,
          isDefault: Value(category.isDefault),
          createdAt: category.createdAt ?? DateTime.now(),
          updatedAt: category.updatedAt ?? DateTime.now(),
        ),
      );
    }

    final expenseCompanions = backup.expenses
        .map(
          (expense) => ExpensesCompanion.insert(
            description: expense.description,
            amount: expense.amount,
            expenseDate: dateOnly(expense.expenseDate!),
            createdAt: expense.createdAt!,
            updatedAt: expense.updatedAt ?? DateTime.now(),
            categoryId: Value(expense.categoryId),
            note: Value(expense.note),
          ),
        )
        .toList();

    await _db.replaceAllData(
      newCategories: categoryCompanions,
      newExpenses: expenseCompanions,
      newSettings: backup.settings,
    );

    return RestoreResult(
      importedExpenses: expenseCompanions.length,
      skippedExpenses: 0,
      importedCategories: categoryCompanions.length,
      settingsRestored: true,
      mode: BackupRestoreMode.replace,
    );
  }

  // ---------------------------------------------------------------------------
  // Parsing and validation
  // ---------------------------------------------------------------------------

  _BackupFile _parse(String contents) {
    Object? decoded;
    try {
      decoded = jsonDecode(contents);
    } on FormatException {
      throw const BackupException(
        'This file is not valid JSON. Choose a Daily Expense backup.',
      );
    }
    if (decoded is! Map<String, dynamic>) {
      throw const BackupException('The backup file has an invalid structure.');
    }
    if (decoded['format'] != AppConstants.backupFormat) {
      throw const BackupException('This is not a Daily Expense backup file.');
    }
    final version = decoded['version'];
    if (version is! int ||
        version < 1 ||
        version > AppConstants.backupVersion) {
      throw const BackupException('This backup version is not supported.');
    }

    final rawCategories = decoded['categories'];
    final rawExpenses = decoded['expenses'];
    if (rawCategories is! List || rawExpenses is! List) {
      throw const BackupException(
        'The backup is missing its categories or expenses.',
      );
    }

    final categoryIds = <int>{};
    final categoryNames = <String>{};
    final categories = <_BackupCategory>[];
    for (var i = 0; i < rawCategories.length; i++) {
      final item = rawCategories[i];
      if (item is! Map<String, dynamic>) {
        throw BackupException('Category ${i + 1} is invalid.');
      }
      final id = _requireInt(item, 'id', 'Category ${i + 1}');
      final name = _requireString(item, 'name', 'Category ${i + 1}').trim();
      final icon = _requireString(item, 'icon', 'Category ${i + 1}').trim();
      if (name.isEmpty || name.length > 60) {
        throw BackupException('Category ${i + 1} has an invalid name.');
      }
      if (icon.isEmpty || icon.length > 40) {
        throw BackupException('Category "$name" has an invalid icon.');
      }
      if (!categoryIds.add(id)) {
        throw BackupException('The backup contains duplicate category IDs.');
      }
      if (!categoryNames.add(name.toLowerCase())) {
        throw BackupException('The backup contains duplicate category names.');
      }
      categories.add(
        _BackupCategory(
          id: id,
          name: name,
          icon: icon,
          color: _requireInt(item, 'color', 'Category "$name"'),
          isDefault: item['isDefault'] == true,
          createdAt: _optionalDate(item['createdAt']),
          updatedAt: _optionalDate(item['updatedAt']),
        ),
      );
    }

    final expenses = <_BackupExpense>[];
    for (var i = 0; i < rawExpenses.length; i++) {
      final item = rawExpenses[i];
      if (item is! Map<String, dynamic>) {
        throw BackupException('Expense ${i + 1} is invalid.');
      }
      final description = _requireString(
        item,
        'description',
        'Expense ${i + 1}',
      ).trim();
      if (description.isEmpty || description.length > 500) {
        throw BackupException('Expense ${i + 1} has an invalid description.');
      }
      final amount = _requireInt(item, 'amount', 'Expense ${i + 1}');
      if (amount <= 0) {
        throw BackupException(
          'Expense "$description" must have an amount greater than zero.',
        );
      }
      final date = _optionalDate(item['expenseDate']);
      if (date == null) {
        throw BackupException('Expense "$description" has no valid date.');
      }
      final rawCategoryId = item['categoryId'];
      int? categoryId;
      if (rawCategoryId != null) {
        if (rawCategoryId is! int || !categoryIds.contains(rawCategoryId)) {
          throw BackupException(
            'Expense "$description" refers to a missing category.',
          );
        }
        categoryId = rawCategoryId;
      }
      final rawNote = item['note'];
      if (rawNote != null && rawNote is! String) {
        throw BackupException('Expense "$description" has an invalid note.');
      }
      final createdAt = _optionalDate(item['createdAt']);
      if (createdAt == null) {
        throw BackupException('Expense "$description" has no created date.');
      }
      expenses.add(
        _BackupExpense(
          id: item['id'] is int ? item['id'] as int : i,
          description: description,
          amount: amount,
          categoryId: categoryId,
          expenseDate: date,
          note: (rawNote as String?)?.trim().isEmpty == true ? null : rawNote,
          createdAt: createdAt,
          updatedAt: _optionalDate(item['updatedAt']),
        ),
      );
    }

    final rawSettings = decoded['settings'];
    final settings = <String, String>{};
    if (rawSettings != null) {
      if (rawSettings is! Map<String, dynamic>) {
        throw const BackupException('The backup settings are invalid.');
      }
      for (final entry in rawSettings.entries) {
        if (entry.value is! String) {
          throw const BackupException('The backup settings are invalid.');
        }
        settings[entry.key] = entry.value as String;
      }
    }

    return _BackupFile(
      exportedAt: _optionalDate(decoded['exportedAt']),
      categories: categories,
      expenses: expenses,
      settings: settings,
    );
  }

  int _requireInt(Map<String, dynamic> map, String key, String label) {
    final value = map[key];
    if (value is! int) {
      throw BackupException('$label has an invalid "$key".');
    }
    return value;
  }

  String _requireString(Map<String, dynamic> map, String key, String label) {
    final value = map[key];
    if (value is! String) {
      throw BackupException('$label has an invalid "$key".');
    }
    return value;
  }

  DateTime? _optionalDate(Object? value) {
    if (value is! String || value.isEmpty) return null;
    final parsed = DateTime.tryParse(value);
    return parsed;
  }

  String _csvEscape(String value) {
    final escaped = value.replaceAll('"', '""');
    if (escaped.contains(',') ||
        escaped.contains('"') ||
        escaped.contains('\n') ||
        escaped.contains('\r')) {
      return '"$escaped"';
    }
    return escaped;
  }
}

class _BackupFile {
  const _BackupFile({
    required this.exportedAt,
    required this.categories,
    required this.expenses,
    required this.settings,
  });

  final DateTime? exportedAt;
  final List<_BackupCategory> categories;
  final List<_BackupExpense> expenses;
  final Map<String, String> settings;

  Map<String, Object?> toJson() => {
    'format': AppConstants.backupFormat,
    'version': AppConstants.backupVersion,
    'appVersion': AppConstants.appVersion,
    'currency': AppConstants.currencyCode,
    'exportedAt': exportedAt?.toIso8601String(),
    'categories': [for (final category in categories) category.toJson()],
    'expenses': [for (final expense in expenses) expense.toJson()],
    'settings': settings,
  };
}

class _BackupCategory {
  const _BackupCategory({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    required this.isDefault,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String name;
  final String icon;
  final int color;
  final bool isDefault;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'icon': icon,
    'color': color,
    'isDefault': isDefault,
    'createdAt': createdAt?.toIso8601String(),
    'updatedAt': updatedAt?.toIso8601String(),
  };
}

class _BackupExpense {
  const _BackupExpense({
    required this.id,
    required this.description,
    required this.amount,
    required this.categoryId,
    required this.expenseDate,
    required this.note,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String description;
  final int amount;
  final int? categoryId;
  final DateTime? expenseDate;
  final String? note;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Map<String, Object?> toJson() => {
    'id': id,
    'description': description,
    'amount': amount,
    'categoryId': categoryId,
    'expenseDate': expenseDate?.toIso8601String(),
    'note': note,
    'createdAt': createdAt?.toIso8601String(),
    'updatedAt': updatedAt?.toIso8601String(),
  };
}
