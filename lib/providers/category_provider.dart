import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../core/database/app_database.dart';
import '../core/utils/habit_type.dart';
import '../data/models/category_model.dart';
import '../data/models/subcategory_model.dart';
import '../data/repositories/category_repository.dart';

final _uuid = Uuid();

final categoryRepositoryProvider = Provider<CategoryRepository>(
  (ref) => CategoryRepository(AppDatabase.instance),
);

// ---------------------------------------------------------------------------
// Categories
// ---------------------------------------------------------------------------

class CategoryNotifier extends StateNotifier<AsyncValue<List<CategoryModel>>> {
  final CategoryRepository _repo;

  CategoryNotifier(this._repo) : super(const AsyncLoading()) {
    load();
  }

  Future<void> load() async {
    try {
      state = AsyncData(await _repo.getCategories());
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  Future<CategoryModel> add({
    required String name,
    required int colorValue,
    required String iconKey,
  }) async {
    final category = CategoryModel(
      id: _uuid.v4(),
      name: name.trim(),
      colorValue: colorValue,
      iconKey: iconKey,
      sortOrder: await _repo.nextCategorySortOrder(),
      createdAt: DateTime.now(),
      isUserCreated: true,
    );
    await _repo.insertCategory(category);
    await load();
    return category;
  }

  Future<void> update(CategoryModel category) async {
    await _repo.updateCategory(category);
    await load();
  }

  Future<void> remove(String id) async {
    await _repo.deleteCategory(id);
    await load();
  }
}

final categoryProvider =
    StateNotifierProvider<CategoryNotifier, AsyncValue<List<CategoryModel>>>(
  (ref) => CategoryNotifier(ref.watch(categoryRepositoryProvider)),
);

/// Unwrapped list for widgets that only need the data (fewer rebuilds than
/// watching the full AsyncValue).
final categoryListProvider = Provider<List<CategoryModel>>((ref) {
  return ref.watch(categoryProvider).valueOrNull ?? const [];
});

/// Fast id -> category lookup, e.g. to resolve a live color while editing.
final categoryByIdProvider = Provider.family<CategoryModel?, String>((ref, id) {
  for (final c in ref.watch(categoryListProvider)) {
    if (c.id == id) return c;
  }
  return null;
});

// ---------------------------------------------------------------------------
// Subcategories
// ---------------------------------------------------------------------------

class SubcategoryNotifier extends StateNotifier<AsyncValue<List<SubcategoryModel>>> {
  final CategoryRepository _repo;

  SubcategoryNotifier(this._repo) : super(const AsyncLoading()) {
    load();
  }

  Future<void> load() async {
    try {
      state = AsyncData(await _repo.getSubcategories());
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  Future<SubcategoryModel> add({
    required String categoryId,
    required String name,
    required HabitType habitType,
    required String iconKey,
  }) async {
    final sub = SubcategoryModel(
      id: _uuid.v4(),
      categoryId: categoryId,
      name: name.trim(),
      habitType: habitType,
      iconKey: iconKey,
      sortOrder: await _repo.nextSubcategorySortOrder(categoryId),
      createdAt: DateTime.now(),
      isUserCreated: true,
    );
    await _repo.insertSubcategory(sub);
    await load();
    return sub;
  }

  Future<void> update(SubcategoryModel sub) async {
    await _repo.updateSubcategory(sub);
    await load();
  }

  Future<void> remove(String id) async {
    await _repo.deleteSubcategory(id);
    await load();
  }
}

final subcategoryProvider =
    StateNotifierProvider<SubcategoryNotifier, AsyncValue<List<SubcategoryModel>>>(
  (ref) => SubcategoryNotifier(ref.watch(categoryRepositoryProvider)),
);

final subcategoryListProvider = Provider<List<SubcategoryModel>>((ref) {
  return ref.watch(subcategoryProvider).valueOrNull ?? const [];
});

/// Subcategories belonging to a given category, ready for a selector.
final subcategoriesForCategoryProvider =
    Provider.family<List<SubcategoryModel>, String>((ref, categoryId) {
  return ref
      .watch(subcategoryListProvider)
      .where((s) => s.categoryId == categoryId)
      .toList();
});
