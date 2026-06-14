import 'package:sqflite/sqflite.dart';
import '../../core/database/app_database.dart';
import '../models/expense_model.dart';

class ExpenseRepository {
  final AppDatabase _db;

  ExpenseRepository(this._db);

  Future<Database> get _database => _db.database;

  Future<List<ExpenseModel>> getAll() async {
    final db = await _database;
    final maps = await db.query('expenses', orderBy: 'date DESC, created_at DESC');
    return maps.map(ExpenseModel.fromMap).toList();
  }

  Future<List<ExpenseModel>> getByDateRange(DateTime from, DateTime to) async {
    final db = await _database;
    final maps = await db.query(
      'expenses',
      where: 'date >= ? AND date <= ?',
      whereArgs: [from.toIso8601String(), to.toIso8601String()],
      orderBy: 'date DESC',
    );
    return maps.map(ExpenseModel.fromMap).toList();
  }

  Future<ExpenseModel?> getById(String id) async {
    final db = await _database;
    final maps = await db.query('expenses', where: 'id = ?', whereArgs: [id], limit: 1);
    if (maps.isEmpty) return null;
    return ExpenseModel.fromMap(maps.first);
  }

  Future<void> insert(ExpenseModel expense) async {
    final db = await _database;
    await db.insert('expenses', expense.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> update(ExpenseModel expense) async {
    final db = await _database;
    await db.update(
      'expenses',
      expense.toMap(),
      where: 'id = ?',
      whereArgs: [expense.id],
    );
  }

  Future<void> delete(String id) async {
    final db = await _database;
    await db.delete('expenses', where: 'id = ?', whereArgs: [id]);
  }

  Future<double> getTotalByMonth(int year, int month) async {
    final db = await _database;
    final from = DateTime(year, month, 1).toIso8601String();
    final to = DateTime(year, month + 1, 1).toIso8601String();
    final result = await db.rawQuery(
      'SELECT COALESCE(SUM(amount), 0) as total FROM expenses WHERE date >= ? AND date < ?',
      [from, to],
    );
    return (result.first['total'] as num).toDouble();
  }
}
