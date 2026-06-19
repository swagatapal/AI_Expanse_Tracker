import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/database/app_database.dart';

/// Handles bi-directional sync between local SQLite and Supabase.
///
/// Cloud schema required (run once in Supabase SQL editor):
/// ─────────────────────────────────────────────────────────
///   CREATE TABLE cloud_categories (
///     id TEXT PRIMARY KEY, user_id TEXT NOT NULL,
///     name TEXT NOT NULL, color_value INTEGER NOT NULL,
///     icon_key TEXT NOT NULL, sort_order INTEGER DEFAULT 0,
///     created_at TEXT NOT NULL
///   );
///   CREATE TABLE cloud_subcategories (
///     id TEXT PRIMARY KEY, user_id TEXT NOT NULL,
///     category_id TEXT NOT NULL, name TEXT NOT NULL,
///     habit_type TEXT NOT NULL, icon_key TEXT NOT NULL,
///     sort_order INTEGER DEFAULT 0, created_at TEXT NOT NULL
///   );
///   CREATE TABLE cloud_expenses (
///     id TEXT PRIMARY KEY, user_id TEXT NOT NULL,
///     merchant_name TEXT NOT NULL, amount REAL NOT NULL,
///     date TEXT NOT NULL, category_id TEXT, category_name TEXT NOT NULL,
///     category_color INTEGER, category_icon TEXT,
///     subcategory_id TEXT, subcategory_name TEXT,
///     habit_type TEXT DEFAULT 'neutral', notes TEXT,
///     created_at TEXT NOT NULL, updated_at TEXT NOT NULL,
///     synced_at TIMESTAMPTZ DEFAULT now()
///   );
///
/// All three tables should have RLS disabled for the anon key:
///   ALTER TABLE cloud_categories  DISABLE ROW LEVEL SECURITY;
///   ALTER TABLE cloud_subcategories DISABLE ROW LEVEL SECURITY;
///   ALTER TABLE cloud_expenses     DISABLE ROW LEVEL SECURITY;
/// ─────────────────────────────────────────────────────────

class SyncResult {
  final int categoriesUploaded;
  final int subcategoriesUploaded;
  final int expensesUploaded;

  const SyncResult({
    this.categoriesUploaded = 0,
    this.subcategoriesUploaded = 0,
    this.expensesUploaded = 0,
  });

  int get total => categoriesUploaded + subcategoriesUploaded + expensesUploaded;
}

class RestoreResult {
  final int categoriesRestored;
  final int subcategoriesRestored;
  final int expensesRestored;

  const RestoreResult({
    this.categoriesRestored = 0,
    this.subcategoriesRestored = 0,
    this.expensesRestored = 0,
  });

  int get total => categoriesRestored + subcategoriesRestored + expensesRestored;
}

class SyncService {
  static final SyncService _instance = SyncService._();
  factory SyncService() => _instance;
  SyncService._();

  SupabaseClient get _cloud => Supabase.instance.client;

  // Flutter Color values are unsigned 32-bit (e.g. 0xFF6C63FF = 4284866559),
  // which overflows PostgreSQL's signed integer column. Convert to signed int32
  // when uploading, and back to unsigned when restoring.
  static int _toCloudColor(dynamic val) => (val as int).toSigned(32);
  static int _fromCloudColor(dynamic val) => (val as int).toUnsigned(32);

  // ── Push local → cloud ───────────────────────────────────────────────────

  Future<SyncResult> syncToCloud(String userId) async {
    final db = await AppDatabase.instance.database;

    // --- categories ---
    // Only sync user-created categories; defaults are seeded from code on every install.
    final cats = await db.query('categories', where: 'is_user_created = 1');
    if (cats.isNotEmpty) {
      await _cloud.from('cloud_categories').upsert(
        cats
            .map((c) => {
                  'id': c['id'],
                  'user_id': userId,
                  'name': c['name'],
                  'color_value': _toCloudColor(c['color_value']),
                  'icon_key': c['icon_key'],
                  'sort_order': c['sort_order'],
                  'created_at': c['created_at'],
                })
            .toList(),
        onConflict: 'id',
      );
    }

    // --- subcategories ---
    // Only sync user-created subcategories.
    final subs = await db.query('subcategories', where: 'is_user_created = 1');
    if (subs.isNotEmpty) {
      await _cloud.from('cloud_subcategories').upsert(
        subs
            .map((s) => {
                  'id': s['id'],
                  'user_id': userId,
                  'category_id': s['category_id'],
                  'name': s['name'],
                  'habit_type': s['habit_type'],
                  'icon_key': s['icon_key'],
                  'sort_order': s['sort_order'],
                  'created_at': s['created_at'],
                })
            .toList(),
        onConflict: 'id',
      );
    }

    // --- expenses ---
    final exps = await db.query('expenses');
    if (exps.isNotEmpty) {
      await _cloud.from('cloud_expenses').upsert(
        exps
            .map((e) => {
                  'id': e['id'],
                  'user_id': userId,
                  'merchant_name': e['merchant_name'],
                  'amount': e['amount'],
                  'date': e['date'],
                  'category_id': e['category_id'],
                  'category_name': e['category_name'],
                  'category_color': _toCloudColor(e['category_color']),
                  'category_icon': e['category_icon'],
                  'subcategory_id': e['subcategory_id'],
                  'subcategory_name': e['subcategory_name'],
                  'habit_type': e['habit_type'],
                  'notes': e['notes'],
                  'created_at': e['created_at'],
                  'updated_at': e['updated_at'],
                })
            .toList(),
        onConflict: 'id',
      );
    }

    return SyncResult(
      categoriesUploaded: cats.length,
      subcategoriesUploaded: subs.length,
      expensesUploaded: exps.length,
    );
  }

  // ── Pull cloud → local ───────────────────────────────────────────────────

  Future<RestoreResult> restoreFromCloud(String userId) async {
    final db = await AppDatabase.instance.database;

    // --- categories ---
    final cloudCats = await _cloud
        .from('cloud_categories')
        .select()
        .eq('user_id', userId)
        .order('sort_order');

    int catsRestored = 0;
    for (final c in cloudCats) {
      final exists = await db.query(
        'categories',
        where: 'id = ?',
        whereArgs: [c['id']],
        limit: 1,
      );
      if (exists.isEmpty) {
        await db.insert('categories', {
          'id': c['id'],
          'name': c['name'],
          'color_value': _fromCloudColor(c['color_value']),
          'icon_key': c['icon_key'],
          'sort_order': c['sort_order'] ?? 0,
          'created_at': c['created_at'],
          'is_user_created': 1,
        });
        catsRestored++;
      }
    }

    // --- subcategories ---
    final cloudSubs = await _cloud
        .from('cloud_subcategories')
        .select()
        .eq('user_id', userId)
        .order('sort_order');

    int subsRestored = 0;
    for (final s in cloudSubs) {
      final exists = await db.query(
        'subcategories',
        where: 'id = ?',
        whereArgs: [s['id']],
        limit: 1,
      );
      if (exists.isEmpty) {
        await db.insert('subcategories', {
          'id': s['id'],
          'category_id': s['category_id'],
          'name': s['name'],
          'habit_type': s['habit_type'],
          'icon_key': s['icon_key'],
          'sort_order': s['sort_order'] ?? 0,
          'created_at': s['created_at'],
          'is_user_created': 1,
        });
        subsRestored++;
      }
    }

    // --- expenses ---
    final cloudExps = await _cloud
        .from('cloud_expenses')
        .select()
        .eq('user_id', userId)
        .order('date', ascending: false);

    int expsRestored = 0;
    for (final e in cloudExps) {
      final exists = await db.query(
        'expenses',
        where: 'id = ?',
        whereArgs: [e['id']],
        limit: 1,
      );
      if (exists.isEmpty) {
        await db.insert('expenses', {
          'id': e['id'],
          'merchant_name': e['merchant_name'],
          'amount': e['amount'],
          'date': e['date'],
          'category_id': e['category_id'] ?? '',
          'category_name': e['category_name'],
          'category_color': _fromCloudColor(e['category_color'] ?? -1779333530),
          'category_icon': e['category_icon'] ?? 'others',
          'subcategory_id': e['subcategory_id'],
          'subcategory_name': e['subcategory_name'],
          'habit_type': e['habit_type'] ?? 'neutral',
          'notes': e['notes'],
          'receipt_image_path': null,
          'created_at': e['created_at'],
          'updated_at': e['updated_at'],
        });
        expsRestored++;
      }
    }

    return RestoreResult(
      categoriesRestored: catsRestored,
      subcategoriesRestored: subsRestored,
      expensesRestored: expsRestored,
    );
  }
}
