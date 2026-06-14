import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../utils/default_catalog.dart';

class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();

  static Database? _db;

  Future<Database> get database async {
    _db ??= await _initDatabase();
    return _db!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'expense_tracker.db');

    return openDatabase(
      path,
      version: 2,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
    );
  }

  // ---------------------------------------------------------------------------
  // Schema
  // ---------------------------------------------------------------------------

  Future<void> _createCategoryTables(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE categories (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        color_value INTEGER NOT NULL,
        icon_key TEXT NOT NULL,
        sort_order INTEGER NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE subcategories (
        id TEXT PRIMARY KEY,
        category_id TEXT NOT NULL,
        name TEXT NOT NULL,
        habit_type TEXT NOT NULL,
        icon_key TEXT NOT NULL,
        sort_order INTEGER NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_subcategories_category ON subcategories(category_id)',
    );
  }

  Future<void> _createExpensesTable(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE expenses (
        id TEXT PRIMARY KEY,
        merchant_name TEXT NOT NULL,
        amount REAL NOT NULL,
        date TEXT NOT NULL,
        category_id TEXT NOT NULL,
        category_name TEXT NOT NULL,
        category_color INTEGER NOT NULL,
        category_icon TEXT NOT NULL,
        subcategory_id TEXT,
        subcategory_name TEXT,
        habit_type TEXT NOT NULL DEFAULT 'neutral',
        notes TEXT,
        receipt_image_path TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await db.execute('CREATE INDEX idx_expenses_date ON expenses(date)');
    await db.execute('CREATE INDEX idx_expenses_habit ON expenses(habit_type)');
  }

  Future<void> _seedDefaults(DatabaseExecutor db) async {
    final now = DateTime.now().toIso8601String();
    final batch = db.batch();
    for (var ci = 0; ci < DefaultCatalog.categories.length; ci++) {
      final cat = DefaultCatalog.categories[ci];
      batch.insert('categories', {
        'id': cat.id,
        'name': cat.name,
        'color_value': cat.colorValue,
        'icon_key': cat.iconKey,
        'sort_order': ci,
        'created_at': now,
      });
      for (var si = 0; si < cat.subcategories.length; si++) {
        final sub = cat.subcategories[si];
        batch.insert('subcategories', {
          'id': sub.id,
          'category_id': cat.id,
          'name': sub.name,
          'habit_type': sub.habit.dbValue,
          'icon_key': sub.iconKey,
          'sort_order': si,
          'created_at': now,
        });
      }
    }
    await batch.commit(noResult: true);
  }

  // ---------------------------------------------------------------------------
  // Lifecycle
  // ---------------------------------------------------------------------------

  Future<void> _onCreate(Database db, int version) async {
    await _createCategoryTables(db);
    await _seedDefaults(db);
    await _createExpensesTable(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _migrateV1ToV2(db);
    }
  }

  /// v1 stored a single `category` text column on expenses and had no category
  /// tables. We introduce the category/subcategory tables, seed defaults, then
  /// rebuild the expenses table mapping each old category name to a seeded
  /// category (falling back to "Others"). Habit defaults to neutral.
  Future<void> _migrateV1ToV2(Database db) async {
    await db.transaction((txn) async {
      await _createCategoryTables(txn);
      await _seedDefaults(txn);

      await txn.execute('ALTER TABLE expenses RENAME TO expenses_old');
      await _createExpensesTable(txn);

      await txn.execute('''
        INSERT INTO expenses (
          id, merchant_name, amount, date,
          category_id, category_name, category_color, category_icon,
          subcategory_id, subcategory_name, habit_type,
          notes, receipt_image_path, created_at, updated_at
        )
        SELECT
          o.id, o.merchant_name, o.amount, o.date,
          COALESCE(c.id, '${DefaultCatalog.fallbackCategoryId}'),
          COALESCE(c.name, (SELECT name FROM categories WHERE id = '${DefaultCatalog.fallbackCategoryId}')),
          COALESCE(c.color_value, (SELECT color_value FROM categories WHERE id = '${DefaultCatalog.fallbackCategoryId}')),
          COALESCE(c.icon_key, (SELECT icon_key FROM categories WHERE id = '${DefaultCatalog.fallbackCategoryId}')),
          NULL, NULL, 'neutral',
          o.notes, o.receipt_image_path, o.created_at, o.updated_at
        FROM expenses_old o
        LEFT JOIN categories c ON LOWER(c.name) = LOWER(o.category)
      ''');

      await txn.execute('DROP TABLE expenses_old');
      await txn.execute('CREATE INDEX idx_expenses_date ON expenses(date)');
      await txn.execute('CREATE INDEX idx_expenses_habit ON expenses(habit_type)');
    });
  }
}
