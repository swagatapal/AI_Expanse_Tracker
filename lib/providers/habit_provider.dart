import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/utils/habit_type.dart';
import '../data/models/expense_model.dart';
import 'expense_provider.dart';

/// Aggregated good / neutral / bad spending over some set of expenses.
class HabitBreakdown {
  final double good;
  final double neutral;
  final double bad;
  final int badCount;

  const HabitBreakdown({
    this.good = 0,
    this.neutral = 0,
    this.bad = 0,
    this.badCount = 0,
  });

  double get total => good + neutral + bad;
  bool get isEmpty => total <= 0;

  double amountOf(HabitType type) {
    switch (type) {
      case HabitType.good:
        return good;
      case HabitType.neutral:
        return neutral;
      case HabitType.bad:
        return bad;
    }
  }

  /// Fraction (0..1) of total spend for the given habit type.
  double fractionOf(HabitType type) => total > 0 ? amountOf(type) / total : 0;

  /// Bad spend as a share of (good + bad), ignoring neutral — a cleaner
  /// "discipline" signal than including unavoidable neutral spend.
  double get badVsGoodRatio {
    final base = good + bad;
    return base > 0 ? bad / base : 0;
  }

  /// A short, encouraging or cautionary message based on the bad-habit share.
  String get insight {
    if (isEmpty) return 'No spending recorded yet.';
    final pct = (fractionOf(HabitType.bad) * 100).round();
    if (bad <= 0) return 'Great! No spending on bad habits.';
    if (pct < 10) return 'You\'re doing well — bad habits are a small slice.';
    if (pct < 25) return 'Keep an eye on it — $pct% went to bad habits.';
    if (pct < 50) return 'Heads up: $pct% went to bad habits. Room to improve.';
    return 'Warning: $pct% went to bad habits. Try to cut back.';
  }

  static HabitBreakdown from(Iterable<ExpenseModel> expenses) {
    double good = 0, neutral = 0, bad = 0;
    int badCount = 0;
    for (final e in expenses) {
      switch (e.habitType) {
        case HabitType.good:
          good += e.amount;
        case HabitType.neutral:
          neutral += e.amount;
        case HabitType.bad:
          bad += e.amount;
          badCount++;
      }
    }
    return HabitBreakdown(good: good, neutral: neutral, bad: bad, badCount: badCount);
  }
}

/// A subcategory ranked by how much was spent on it (used to surface the
/// biggest bad-habit drains).
class SubcategorySpend {
  final String name;
  final double amount;
  final HabitType habitType;

  const SubcategorySpend({
    required this.name,
    required this.amount,
    required this.habitType,
  });
}

List<SubcategorySpend> _rankBadHabits(Iterable<ExpenseModel> expenses) {
  final totals = <String, double>{};
  for (final e in expenses) {
    if (e.habitType != HabitType.bad) continue;
    final name = e.subcategoryName ?? e.categoryName;
    totals[name] = (totals[name] ?? 0) + e.amount;
  }
  final list = totals.entries
      .map((e) => SubcategorySpend(name: e.key, amount: e.value, habitType: HabitType.bad))
      .toList()
    ..sort((a, b) => b.amount.compareTo(a.amount));
  return list;
}

// --- Home-facing providers ---

final todayHabitProvider = Provider<HabitBreakdown>((ref) {
  final now = DateTime.now();
  final expenses = ref.watch(allExpensesProvider).where(
        (e) => e.date.year == now.year && e.date.month == now.month && e.date.day == now.day,
      );
  return HabitBreakdown.from(expenses);
});

final monthHabitProvider = Provider<HabitBreakdown>((ref) {
  return HabitBreakdown.from(ref.watch(currentMonthExpensesProvider));
});

final monthTopBadHabitsProvider = Provider<List<SubcategorySpend>>((ref) {
  return _rankBadHabits(ref.watch(currentMonthExpensesProvider));
});

/// Exposed so other layers (e.g. statistics over a custom period) can reuse the
/// same bad-habit ranking logic.
List<SubcategorySpend> rankBadHabits(Iterable<ExpenseModel> expenses) =>
    _rankBadHabits(expenses);
