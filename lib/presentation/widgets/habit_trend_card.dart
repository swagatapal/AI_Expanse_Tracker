import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/utils/currency_formatter.dart';
import '../../providers/habit_provider.dart';

const double _kRadius = 8;

/// Line-chart card showing good vs bad daily spending over the last [days] days.
class HabitTrendLineCard extends ConsumerWidget {
  final int days;

  const HabitTrendLineCard({super.key, required this.days});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trend = ref.watch(habitTrendProvider(days));

    return _TrendCard(
      title: 'Habit Trend',
      days: days,
      child: trend.isEmpty
          ? const _EmptyTrend()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _LegendTotal(
                      color: AppColors.success,
                      label: 'Good',
                      amount: trend.goodTotal,
                    ),
                    const SizedBox(width: 16),
                    _LegendTotal(
                      color: AppColors.error,
                      label: 'Bad',
                      amount: trend.badTotal,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Expanded(child: _TrendLineChart(trend: trend)),
              ],
            ),
    );
  }
}

/// Bar-chart card comparing good vs bad spending across buckets of the last
/// [days] days, with increase/decrease percentages vs the previous window.
class HabitTrendBarCard extends ConsumerWidget {
  final int days;

  const HabitTrendBarCard({super.key, required this.days});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trend = ref.watch(habitTrendProvider(days));
    final buckets = trend.buckets(days <= 10 ? 5 : 6);

    return _TrendCard(
      title: 'Habit Comparison',
      days: days,
      child: trend.isEmpty
          ? const _EmptyTrend()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _ChangeStat(
                        label: 'Good',
                        color: AppColors.success,
                        amount: trend.goodTotal,
                        changePct: trend.goodChangePct,
                        isGoodHabit: true,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _ChangeStat(
                        label: 'Bad',
                        color: AppColors.error,
                        amount: trend.badTotal,
                        changePct: trend.badChangePct,
                        isGoodHabit: false,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Expanded(child: _TrendBarChart(buckets: buckets)),
              ],
            ),
    );
  }
}

// ---------------------------------------------------------------------------
// Shared card shell
// ---------------------------------------------------------------------------

class _TrendCard extends StatelessWidget {
  final String title;
  final int days;
  final Widget child;

  const _TrendCard({required this.title, required this.days, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(_kRadius),
        boxShadow: [
          BoxShadow(color: AppColors.shadow, blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: AppTextStyles.headlineSmall)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(_kRadius),
                ),
                child: Text('Last $days days',
                    style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(child: child),
        ],
      ),
    );
  }
}

class _EmptyTrend extends StatelessWidget {
  const _EmptyTrend();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.show_chart_rounded, color: AppColors.textLight, size: 28),
          const SizedBox(height: 8),
          Text('No good/bad spending yet', style: AppTextStyles.bodySmall),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Charts
// ---------------------------------------------------------------------------

class _TrendLineChart extends StatelessWidget {
  final HabitTrend trend;

  const _TrendLineChart({required this.trend});

  @override
  Widget build(BuildContext context) {
    final maxY = trend.maxDaily > 0 ? trend.maxDaily * 1.25 : 10.0;
    final points = trend.points;
    final lastIndex = points.length - 1;
    final midIndex = lastIndex ~/ 2;

    List<FlSpot> spots(double Function(HabitTrendPoint) sel) =>
        [for (var i = 0; i < points.length; i++) FlSpot(i.toDouble(), sel(points[i]))];

    return LineChart(
      LineChartData(
        minX: 0,
        maxX: lastIndex.toDouble(),
        minY: 0,
        maxY: maxY,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: maxY / 3,
          getDrawingHorizontalLine: (_) => const FlLine(color: AppColors.divider, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 22,
              interval: 1,
              getTitlesWidget: (value, _) {
                final i = value.toInt();
                if (i != 0 && i != midIndex && i != lastIndex) return const SizedBox.shrink();
                if (i < 0 || i >= points.length) return const SizedBox.shrink();
                final d = points[i].date;
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text('${d.day}/${d.month}', style: AppTextStyles.caption),
                );
              },
            ),
          ),
        ),
        lineTouchData: const LineTouchData(enabled: false),
        lineBarsData: [
          _line(spots((p) => p.good), AppColors.success),
          _line(spots((p) => p.bad), AppColors.error),
        ],
      ),
    );
  }

  LineChartBarData _line(List<FlSpot> spots, Color color) {
    return LineChartBarData(
      spots: spots,
      isCurved: true,
      curveSmoothness: 0.25,
      color: color,
      barWidth: 2.5,
      dotData: const FlDotData(show: false),
      belowBarData: BarAreaData(show: true, color: color.withValues(alpha: 0.08)),
    );
  }
}

class _TrendBarChart extends StatelessWidget {
  final List<HabitBucket> buckets;

  const _TrendBarChart({required this.buckets});

  @override
  Widget build(BuildContext context) {
    var maxV = 0.0;
    for (final b in buckets) {
      if (b.good > maxV) maxV = b.good;
      if (b.bad > maxV) maxV = b.bad;
    }
    final maxY = maxV > 0 ? maxV * 1.25 : 10.0;

    return BarChart(
      BarChartData(
        maxY: maxY,
        alignment: BarChartAlignment.spaceAround,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: maxY / 3,
          getDrawingHorizontalLine: (_) => const FlLine(color: AppColors.divider, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 22,
              getTitlesWidget: (value, _) {
                final i = value.toInt();
                if (i < 0 || i >= buckets.length) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(buckets[i].label, style: AppTextStyles.caption),
                );
              },
            ),
          ),
        ),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) => AppColors.textPrimary,
            tooltipRoundedRadius: _kRadius,
            getTooltipItem: (group, _, rod, _) => BarTooltipItem(
              CurrencyFormatter.format(rod.toY),
              const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 11),
            ),
          ),
        ),
        barGroups: [
          for (var i = 0; i < buckets.length; i++)
            BarChartGroupData(
              x: i,
              barsSpace: 4,
              barRods: [
                _rod(buckets[i].good, AppColors.success),
                _rod(buckets[i].bad, AppColors.error),
              ],
            ),
        ],
      ),
    );
  }

  BarChartRodData _rod(double y, Color color) => BarChartRodData(
        toY: y,
        color: color,
        width: 7,
        borderRadius: BorderRadius.circular(3),
      );
}

// ---------------------------------------------------------------------------
// Small pieces
// ---------------------------------------------------------------------------

class _LegendTotal extends StatelessWidget {
  final Color color;
  final String label;
  final double amount;

  const _LegendTotal({required this.color, required this.label, required this.amount});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
        ),
        const SizedBox(width: 6),
        Text('$label ', style: AppTextStyles.caption),
        Text(
          CurrencyFormatter.format(amount),
          style: AppTextStyles.labelMedium.copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}

class _ChangeStat extends StatelessWidget {
  final String label;
  final Color color;
  final double amount;
  final double changePct;
  final bool isGoodHabit;

  const _ChangeStat({
    required this.label,
    required this.color,
    required this.amount,
    required this.changePct,
    required this.isGoodHabit,
  });

  @override
  Widget build(BuildContext context) {
    final isUp = changePct > 0;
    final isFlat = changePct == 0;
    // For good habits, an increase is positive; for bad habits, a decrease is.
    final isPositive = isFlat ? true : (isGoodHabit ? isUp : !isUp);
    final changeColor = isFlat ? AppColors.textSecondary : (isPositive ? AppColors.success : AppColors.error);

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(_kRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
              ),
              const SizedBox(width: 6),
              Text('$label habits',
                  style: AppTextStyles.caption.copyWith(color: color, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            CurrencyFormatter.format(amount),
            style: AppTextStyles.labelLarge.copyWith(color: AppColors.textPrimary),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(
                isFlat ? Icons.remove_rounded : (isUp ? Icons.north_rounded : Icons.south_rounded),
                size: 12,
                color: changeColor,
              ),
              const SizedBox(width: 2),
              Text(
                '${changePct.abs().toStringAsFixed(0)}% vs prev',
                style: AppTextStyles.caption.copyWith(color: changeColor, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
