import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../core/database/app_database.dart';
import '../core/utils/habit_type.dart';
import '../data/models/category_model.dart';
import '../data/models/expense_model.dart';
import '../data/models/subcategory_model.dart';
import '../data/repositories/expense_repository.dart';

final _uuid = Uuid();

final expenseRepositoryProvider = Provider<ExpenseRepository>(
  (ref) => ExpenseRepository(AppDatabase.instance),
);

class ExpenseNotifier extends StateNotifier<AsyncValue<List<ExpenseModel>>> {
  final ExpenseRepository _repository;

  ExpenseNotifier(this._repository) : super(const AsyncLoading()) {
    load();
  }

  Future<void> load() async {
    try {
      final expenses = await _repository.getAll();
      state = AsyncData(expenses);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  Future<void> add({
    required String merchantName,
    required double amount,
    required DateTime date,
    required CategoryModel category,
    SubcategoryModel? subcategory,
    String? notes,
    String? receiptImagePath,
  }) async {
    final now = DateTime.now();
    final expense = ExpenseModel(
      id: _uuid.v4(),
      merchantName: merchantName,
      amount: amount,
      date: date,
      categoryId: category.id,
      categoryName: category.name,
      categoryColorValue: category.colorValue,
      categoryIconKey: category.iconKey,
      subcategoryId: subcategory?.id,
      subcategoryName: subcategory?.name,
      habitType: subcategory?.habitType ?? HabitType.neutral,
      notes: notes,
      receiptImagePath: receiptImagePath,
      createdAt: now,
      updatedAt: now,
    );
    await _repository.insert(expense);
    await load();
  }

  /// Rebuilds an existing expense with a fresh denormalized category snapshot.
  Future<void> edit({
    required ExpenseModel original,
    required String merchantName,
    required double amount,
    required DateTime date,
    required CategoryModel category,
    SubcategoryModel? subcategory,
    String? notes,
  }) async {
    final updated = original.copyWith(
      merchantName: merchantName,
      amount: amount,
      date: date,
      categoryId: category.id,
      categoryName: category.name,
      categoryColorValue: category.colorValue,
      categoryIconKey: category.iconKey,
      subcategoryId: subcategory?.id,
      subcategoryName: subcategory?.name,
      habitType: subcategory?.habitType ?? HabitType.neutral,
      notes: notes,
      updatedAt: DateTime.now(),
      clearSubcategory: subcategory == null,
    );
    await _repository.update(updated);
    await load();
  }

  Future<void> delete(String id) async {
    await _repository.delete(id);
    state = state.whenData((list) => list.where((e) => e.id != id).toList());
  }
}

final expenseProvider =
    StateNotifierProvider<ExpenseNotifier, AsyncValue<List<ExpenseModel>>>(
  (ref) => ExpenseNotifier(ref.watch(expenseRepositoryProvider)),
);

// Derived providers — fine-grained selectors to minimize rebuilds

final currentMonthExpensesProvider = Provider<List<ExpenseModel>>((ref) {
  return ref.watch(expenseProvider).whenOrNull(data: (list) {
        final now = DateTime.now();
        return list
            .where((e) => e.date.year == now.year && e.date.month == now.month)
            .toList();
      }) ??
      [];
});

final allExpensesProvider = Provider<List<ExpenseModel>>((ref) {
  return ref.watch(expenseProvider).whenOrNull(data: (list) => list) ?? [];
});

final totalMonthlyExpenseProvider = Provider<double>((ref) {
  return ref
      .watch(currentMonthExpensesProvider)
      .fold(0.0, (sum, e) => sum + e.amount);
});

final groupedExpensesProvider =
    Provider<Map<String, List<ExpenseModel>>>((ref) {
  final expenses = ref.watch(allExpensesProvider);
  final map = <String, List<ExpenseModel>>{};
  for (final e in expenses) {
    final key = e.date.toIso8601String().substring(0, 10);
    (map[key] ??= []).add(e);
  }
  return map;
});
