import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/utils/app_icons.dart';
import '../data/models/expense_model.dart';
import 'expense_provider.dart';
import 'habit_provider.dart';

enum StatsPeriod { week, month, year }

final statsPeriodProvider = StateProvider<StatsPeriod>((ref) => StatsPeriod.month);

class WeeklyBarData {
  final String label;
  final double amount;
  final int weekIndex;

  const WeeklyBarData({
    required this.label,
    required this.amount,
    required this.weekIndex,
  });
}

/// Spend aggregated per category, using the denormalized snapshot stored on each
/// expense so it works without any live category lookup.
class CategoryStat {
  final String categoryId;
  final String name;
  final Color color;
  final IconData icon;
  final double amount;
  final double percentage;

  const CategoryStat({
    required this.categoryId,
    required this.name,
    required this.color,
    required this.icon,
    required this.amount,
    required this.percentage,
  });
}

class StatisticsData {
  final double totalAmount;
  final List<WeeklyBarData> weeklyData;
  final List<CategoryStat> categoryStats;
  final HabitBreakdown habitBreakdown;
  final List<SubcategorySpend> topBadHabits;

  const StatisticsData({
    required this.totalAmount,
    required this.weeklyData,
    required this.categoryStats,
    required this.habitBreakdown,
    required this.topBadHabits,
  });
}

final statisticsProvider = Provider<StatisticsData>((ref) {
  final period = ref.watch(statsPeriodProvider);
  final allExpenses = ref.watch(allExpensesProvider);

  final now = DateTime.now();
  final filtered = _filterByPeriod(allExpenses, period, now);

  final total = filtered.fold(0.0, (sum, e) => sum + e.amount);
  final weeklyData = _buildWeeklyData(filtered, period, now);
  final categoryStats = _buildCategoryStats(filtered, total);

  return StatisticsData(
    totalAmount: total,
    weeklyData: weeklyData,
    categoryStats: categoryStats,
    habitBreakdown: HabitBreakdown.from(filtered),
    topBadHabits: rankBadHabits(filtered),
  );
});

List<ExpenseModel> _filterByPeriod(
  List<ExpenseModel> expenses,
  StatsPeriod period,
  DateTime now,
) {
  switch (period) {
    case StatsPeriod.week:
      final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
      final from = DateTime(startOfWeek.year, startOfWeek.month, startOfWeek.day);
      return expenses.where((e) => e.date.isAfter(from.subtract(const Duration(seconds: 1)))).toList();
    case StatsPeriod.month:
      return expenses
          .where((e) => e.date.year == now.year && e.date.month == now.month)
          .toList();
    case StatsPeriod.year:
      return expenses.where((e) => e.date.year == now.year).toList();
  }
}

List<WeeklyBarData> _buildWeeklyData(
  List<ExpenseModel> expenses,
  StatsPeriod period,
  DateTime now,
) {
  if (period == StatsPeriod.week) {
    final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final totals = List.filled(7, 0.0);
    for (final e in expenses) {
      final dayIndex = e.date.weekday - 1;
      if (dayIndex >= 0 && dayIndex < 7) totals[dayIndex] += e.amount;
    }
    return List.generate(7, (i) => WeeklyBarData(label: days[i], amount: totals[i], weekIndex: i));
  }

  if (period == StatsPeriod.month) {
    final weeksInMonth = _getWeeksInMonth(now.year, now.month);
    final totals = List.filled(weeksInMonth, 0.0);
    for (final e in expenses) {
      final dayOfMonth = e.date.day;
      final weekIndex = ((dayOfMonth - 1) / 7).floor();
      if (weekIndex < weeksInMonth) totals[weekIndex] += e.amount;
    }
    return List.generate(
      weeksInMonth,
      (i) => WeeklyBarData(label: 'W${i + 1}', amount: totals[i], weekIndex: i),
    );
  }

  // Year — monthly
  final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  final totals = List.filled(12, 0.0);
  for (final e in expenses) {
    totals[e.date.month - 1] += e.amount;
  }
  return List.generate(12, (i) => WeeklyBarData(label: months[i], amount: totals[i], weekIndex: i));
}

int _getWeeksInMonth(int year, int month) {
  final daysInMonth = DateTime(year, month + 1, 0).day;
  return ((daysInMonth) / 7).ceil();
}

List<CategoryStat> _buildCategoryStats(List<ExpenseModel> expenses, double total) {
  final amounts = <String, double>{};
  final samples = <String, ExpenseModel>{};
  for (final e in expenses) {
    amounts[e.categoryId] = (amounts[e.categoryId] ?? 0) + e.amount;
    samples.putIfAbsent(e.categoryId, () => e);
  }
  return amounts.entries.map((entry) {
    final sample = samples[entry.key]!;
    return CategoryStat(
      categoryId: entry.key,
      name: sample.categoryName,
      color: sample.categoryColor,
      icon: AppIcons.resolve(sample.categoryIconKey),
      amount: entry.value,
      percentage: total > 0 ? (entry.value / total * 100) : 0,
    );
  }).toList()
    ..sort((a, b) => b.amount.compareTo(a.amount));
}
