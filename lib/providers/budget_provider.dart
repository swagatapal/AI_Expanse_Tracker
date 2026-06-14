import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'expense_provider.dart';
import 'settings_provider.dart';

/// Budget vs actual spend for a single day.
class DailyBudgetPoint {
  final DateTime date;
  final double budget;
  final double expense;

  const DailyBudgetPoint({
    required this.date,
    required this.budget,
    required this.expense,
  });

  bool get isOver => budget > 0 && expense > budget;
  double get remaining => budget - expense;
}

/// Daily-budget tracking for the current month: the per-day allowance (monthly
/// budget ÷ days in month) compared against what was actually spent each
/// elapsed day.
class BudgetTracking {
  final double monthlyBudget;
  final double dailyBudget;
  final List<DailyBudgetPoint> days; // chronological, day 1 .. today

  const BudgetTracking({
    required this.monthlyBudget,
    required this.dailyBudget,
    required this.days,
  });

  bool get hasBudget => monthlyBudget > 0;

  /// The most recent [count] days (for the compact home card).
  List<DailyBudgetPoint> recent(int count) =>
      days.length <= count ? days : days.sublist(days.length - count);

  int get overBudgetDays => days.where((d) => d.isOver).length;
}

/// Single source of truth for daily-budget tracking. Recomputed only when the
/// budget or the expense list changes.
final budgetTrackingProvider = Provider<BudgetTracking>((ref) {
  final monthlyBudget = ref.watch(settingsProvider).monthlyBudget;
  final monthExpenses = ref.watch(currentMonthExpensesProvider);

  final now = DateTime.now();
  final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
  final dailyBudget = monthlyBudget > 0 ? monthlyBudget / daysInMonth : 0.0;
  final elapsed = now.day; // days 1..today inclusive

  final totals = List<double>.filled(elapsed + 1, 0); // index by day-of-month
  for (final e in monthExpenses) {
    final day = e.date.day;
    if (day >= 1 && day <= elapsed) totals[day] += e.amount;
  }

  final days = [
    for (var d = 1; d <= elapsed; d++)
      DailyBudgetPoint(
        date: DateTime(now.year, now.month, d),
        budget: dailyBudget,
        expense: totals[d],
      ),
  ];

  return BudgetTracking(
    monthlyBudget: monthlyBudget,
    dailyBudget: dailyBudget,
    days: days,
  );
});
