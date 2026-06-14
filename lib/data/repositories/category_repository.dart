import 'package:sqflite/sqflite.dart';
import '../../core/database/app_database.dart';
import '../models/category_model.dart';
import '../models/subcategory_model.dart';

/// Data access for categories and their subcategories.
class CategoryRepository {
  final AppDatabase _db;

  CategoryRepository(this._db);

  Future<Database> get _database => _db.database;

  // --- Categories ---

  Future<List<CategoryModel>> getCategories() async {
    final db = await _database;
    final maps = await db.query('categories', orderBy: 'sort_order ASC, created_at ASC');
    return maps.map(CategoryModel.fromMap).toList();
  }

  Future<void> insertCategory(CategoryModel category) async {
    final db = await _database;
    await db.insert('categories', category.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> updateCategory(CategoryModel category) async {
    final db = await _database;
    await db.update('categories', category.toMap(),
        where: 'id = ?', whereArgs: [category.id]);
  }

  /// Deletes a category and all of its subcategories. Existing expenses keep
  /// their denormalized category snapshot, so historical reports are unaffected.
  Future<void> deleteCategory(String id) async {
    final db = await _database;
    await db.transaction((txn) async {
      await txn.delete('subcategories', where: 'category_id = ?', whereArgs: [id]);
      await txn.delete('categories', where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<int> nextCategorySortOrder() async {
    final db = await _database;
    final result = await db.rawQuery('SELECT COALESCE(MAX(sort_order), -1) + 1 AS next FROM categories');
    return (result.first['next'] as num).toInt();
  }

  // --- Subcategories ---

  Future<List<SubcategoryModel>> getSubcategories() async {
    final db = await _database;
    final maps = await db.query('subcategories', orderBy: 'sort_order ASC, created_at ASC');
    return maps.map(SubcategoryModel.fromMap).toList();
  }

  Future<void> insertSubcategory(SubcategoryModel sub) async {
    final db = await _database;
    await db.insert('subcategories', sub.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> updateSubcategory(SubcategoryModel sub) async {
    final db = await _database;
    await db.update('subcategories', sub.toMap(),
        where: 'id = ?', whereArgs: [sub.id]);
  }

  Future<void> deleteSubcategory(String id) async {
    final db = await _database;
    await db.delete('subcategories', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> nextSubcategorySortOrder(String categoryId) async {
    final db = await _database;
    final result = await db.rawQuery(
      'SELECT COALESCE(MAX(sort_order), -1) + 1 AS next FROM subcategories WHERE category_id = ?',
      [categoryId],
    );
    return (result.first['next'] as num).toInt();
  }
}
