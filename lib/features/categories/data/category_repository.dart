import 'package:drift/drift.dart';

import '../../../database/app_database.dart';
import '../domain/category_entry.dart';

class CategoryRepository {
  CategoryRepository(this._db);

  final AppDatabase _db;

  CategoryEntry _toDomain(CategoryRow row) => CategoryEntry(
    id: row.id,
    name: row.name,
    icon: row.icon,
    color: row.color,
    isDefault: row.isDefault,
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
  );

  Stream<List<CategoryEntry>> watchAll() => _db.watchCategories().map(
    (rows) => rows.map(_toDomain).toList(growable: false),
  );

  Future<List<CategoryEntry>> getAll() async {
    final rows = await _db.allCategories();
    return rows.map(_toDomain).toList(growable: false);
  }

  Future<int> create({
    required String name,
    required String icon,
    required int color,
  }) {
    final now = DateTime.now();
    return _db.insertCategory(
      CategoriesCompanion.insert(
        name: name.trim(),
        icon: icon,
        color: color,
        createdAt: now,
        updatedAt: now,
      ),
    );
  }

  Future<void> update(CategoryEntry category) {
    return _db.updateCategory(
      CategoriesCompanion(
        id: Value(category.id),
        name: Value(category.name.trim()),
        icon: Value(category.icon),
        color: Value(category.color),
        isDefault: Value(category.isDefault),
        createdAt: Value(category.createdAt),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> delete(int id) => _db.deleteCategory(id);
}
