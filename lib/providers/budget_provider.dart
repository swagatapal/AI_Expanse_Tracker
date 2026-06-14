import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/expense_model.dart';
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

/// Daily-budget tracking for one calendar month: the per-day allowance (monthly
/// budget ÷ days in month) compared against what was actually spent each day.
/// For the current month only elapsed days are included; past months are shown
/// in full.
class BudgetTracking {
  final DateTime month; // first day of the tracked month
  final bool isCurrentMonth;
  final double monthlyBudget;
  final double dailyBudget;
  final List<DailyBudgetPoint> days; // chronological

  const BudgetTracking({
    required this.month,
    required this.isCurrentMonth,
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

BudgetTracking _computeTracking(
  double monthlyBudget,
  List<ExpenseModel> allExpenses,
  DateTime month,
  DateTime now,
) {
  final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
  final dailyBudget = monthlyBudget > 0 ? monthlyBudget / daysInMonth : 0.0;
  final isCurrentMonth = month.year == now.year && month.month == now.month;
  final isFuture = month.isAfter(DateTime(now.year, now.month));
  // Current month: up to today. Past month: the whole month. Future: nothing.
  final lastDay = isFuture ? 0 : (isCurrentMonth ? now.day : daysInMonth);

  final totals = List<double>.filled(lastDay + 1, 0); // index by day-of-month
  for (final e in allExpenses) {
    if (e.date.year == month.year && e.date.month == month.month) {
      final day = e.date.day;
      if (day >= 1 && day <= lastDay) totals[day] += e.amount;
    }
  }

  final days = [
    for (var d = 1; d <= lastDay; d++)
      DailyBudgetPoint(
        date: DateTime(month.year, month.month, d),
        budget: dailyBudget,
        expense: totals[d],
      ),
  ];

  return BudgetTracking(
    month: DateTime(month.year, month.month),
    isCurrentMonth: isCurrentMonth,
    monthlyBudget: monthlyBudget,
    dailyBudget: dailyBudget,
    days: days,
  );
}

/// Daily-budget tracking for an arbitrary month (keyed by its first day).
/// Recomputed only when the budget or expense list changes.
final budgetTrackingForMonthProvider =
    Provider.family<BudgetTracking, DateTime>((ref, month) {
  final monthlyBudget = ref.watch(settingsProvider).monthlyBudget;
  final allExpenses = ref.watch(allExpensesProvider);
  return _computeTracking(monthlyBudget, allExpenses, month, DateTime.now());
});

/// Convenience accessor for the current month (used by the home summary card).
final budgetTrackingProvider = Provider<BudgetTracking>((ref) {
  final now = DateTime.now();
  return ref.watch(budgetTrackingForMonthProvider(DateTime(now.year, now.month)));
});

/// First day of the earliest month that has any expense — used to stop the
/// month switcher from paging back past available data.
final earliestExpenseMonthProvider = Provider<DateTime>((ref) {
  final all = ref.watch(allExpensesProvider);
  final now = DateTime.now();
  if (all.isEmpty) return DateTime(now.year, now.month);
  var earliest = all.first.date;
  for (final e in all) {
    if (e.date.isBefore(earliest)) earliest = e.date;
  }
  return DateTime(earliest.year, earliest.month);
});
