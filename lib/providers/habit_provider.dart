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

// ---------------------------------------------------------------------------
// Time-series trends (good vs bad) for the home insight carousel
// ---------------------------------------------------------------------------

/// Good/bad spend for a single day in a trend window.
class HabitTrendPoint {
  final DateTime date;
  final double good;
  final double bad;

  const HabitTrendPoint({required this.date, this.good = 0, this.bad = 0});
}

/// One aggregated time bucket (e.g. a few days grouped together) for bar charts.
class HabitBucket {
  final String label;
  final double good;
  final double bad;

  const HabitBucket({required this.label, required this.good, required this.bad});
}

/// A trailing-window trend of good vs bad spending, plus the totals of the
/// immediately-preceding equal window so we can show increase/decrease %.
class HabitTrend {
  final int days;
  final List<HabitTrendPoint> points; // chronological, length == days
  final double goodTotal;
  final double badTotal;
  final double prevGoodTotal;
  final double prevBadTotal;

  const HabitTrend({
    required this.days,
    required this.points,
    required this.goodTotal,
    required this.badTotal,
    required this.prevGoodTotal,
    required this.prevBadTotal,
  });

  bool get isEmpty => goodTotal <= 0 && badTotal <= 0;

  /// Largest single-day value, for chart scaling.
  double get maxDaily {
    var m = 0.0;
    for (final p in points) {
      if (p.good > m) m = p.good;
      if (p.bad > m) m = p.bad;
    }
    return m;
  }

  /// Percentage change vs the previous window. Positive = increase.
  double get goodChangePct => _pct(goodTotal, prevGoodTotal);
  double get badChangePct => _pct(badTotal, prevBadTotal);

  static double _pct(double current, double previous) {
    if (previous <= 0) return current > 0 ? 100 : 0;
    return (current - previous) / previous * 100;
  }

  /// Aggregate the daily points into [count] contiguous buckets for bar charts.
  List<HabitBucket> buckets(int count) {
    if (points.isEmpty) return const [];
    final size = (points.length / count).ceil();
    final result = <HabitBucket>[];
    for (var start = 0; start < points.length; start += size) {
      final end = (start + size).clamp(0, points.length);
      var good = 0.0, bad = 0.0;
      for (var i = start; i < end; i++) {
        good += points[i].good;
        bad += points[i].bad;
      }
      final d = points[start].date;
      result.add(HabitBucket(label: '${d.day}/${d.month}', good: good, bad: bad));
    }
    return result;
  }
}

HabitTrend _buildHabitTrend(List<ExpenseModel> all, int days, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  final start = today.subtract(Duration(days: days - 1));
  final prevStart = start.subtract(Duration(days: days));

  final good = List<double>.filled(days, 0);
  final bad = List<double>.filled(days, 0);
  var prevGood = 0.0, prevBad = 0.0;

  for (final e in all) {
    if (e.habitType == HabitType.neutral) continue;
    final d = DateTime(e.date.year, e.date.month, e.date.day);
    if (d.isAfter(today)) continue;

    if (d.isBefore(start)) {
      if (!d.isBefore(prevStart)) {
        if (e.habitType == HabitType.good) {
          prevGood += e.amount;
        } else {
          prevBad += e.amount;
        }
      }
      continue;
    }

    final idx = d.difference(start).inDays;
    if (idx < 0 || idx >= days) continue;
    if (e.habitType == HabitType.good) {
      good[idx] += e.amount;
    } else {
      bad[idx] += e.amount;
    }
  }

  final points = List.generate(
    days,
    (i) => HabitTrendPoint(date: start.add(Duration(days: i)), good: good[i], bad: bad[i]),
  );

  return HabitTrend(
    days: days,
    points: points,
    goodTotal: good.fold(0.0, (s, v) => s + v),
    badTotal: bad.fold(0.0, (s, v) => s + v),
    prevGoodTotal: prevGood,
    prevBadTotal: prevBad,
  );
}

/// Trend for the trailing [days] days (e.g. 10 / 30 / 60). Cached per window.
final habitTrendProvider = Provider.family<HabitTrend, int>((ref, days) {
  return _buildHabitTrend(ref.watch(allExpensesProvider), days, DateTime.now());
});
