import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/utils/currency_formatter.dart';
import '../../providers/budget_provider.dart';

const double _kRadius = 8;

/// Grouped bar chart comparing each day's budget allowance against the actual
/// spend. [onGradient] switches to a light-on-dark palette so the same widget
/// reads well inside the purple summary card and on a white surface.
class BudgetBarChart extends StatelessWidget {
  final List<DailyBudgetPoint> points;
  final bool onGradient;

  const BudgetBarChart({
    super.key,
    required this.points,
    this.onGradient = false,
  });

  Color get _budgetColor =>
      onGradient ? Colors.white.withValues(alpha: 0.35) : AppColors.primary.withValues(alpha: 0.25);
  Color get _underColor => onGradient ? Colors.white : AppColors.primary;
  Color get _overColor => onGradient ? AppColors.warning : AppColors.error;
  Color get _gridColor =>
      onGradient ? Colors.white.withValues(alpha: 0.15) : AppColors.divider;
  Color get _labelColor => onGradient ? Colors.white.withValues(alpha: 0.85) : AppColors.textLight;
  Color get _tooltipColor => onGradient ? AppColors.primaryDark : AppColors.textPrimary;

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) {
      return Center(
        child: Text(
          'No spending data yet',
          style: AppTextStyles.caption.copyWith(color: _labelColor),
        ),
      );
    }

    var maxV = 0.0;
    for (final p in points) {
      if (p.budget > maxV) maxV = p.budget;
      if (p.expense > maxV) maxV = p.expense;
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
          getDrawingHorizontalLine: (_) => FlLine(color: _gridColor, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 20,
              getTitlesWidget: (value, _) {
                final i = value.toInt();
                if (i < 0 || i >= points.length) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    '${points[i].date.day}',
                    style: AppTextStyles.caption.copyWith(color: _labelColor),
                  ),
                );
              },
            ),
          ),
        ),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) => _tooltipColor,
            tooltipRoundedRadius: _kRadius,
            getTooltipItem: (group, _, rod, rodIndex) => BarTooltipItem(
              '${rodIndex == 0 ? 'Budget' : 'Spent'}\n${CurrencyFormatter.format(rod.toY)}',
              const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 11),
            ),
          ),
        ),
        barGroups: [
          for (var i = 0; i < points.length; i++)
            BarChartGroupData(
              x: i,
              barsSpace: 3,
              barRods: [
                _rod(points[i].budget, _budgetColor),
                _rod(points[i].expense, points[i].isOver ? _overColor : _underColor),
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

/// A small inline legend describing the budget bar chart.
class BudgetBarLegend extends StatelessWidget {
  final bool onGradient;

  const BudgetBarLegend({super.key, this.onGradient = false});

  @override
  Widget build(BuildContext context) {
    final labelColor = onGradient ? Colors.white.withValues(alpha: 0.85) : AppColors.textSecondary;
    return Row(
      children: [
        _dot(onGradient ? Colors.white.withValues(alpha: 0.45) : AppColors.primary.withValues(alpha: 0.25)),
        _label('Budget', labelColor),
        const SizedBox(width: 12),
        _dot(onGradient ? Colors.white : AppColors.primary),
        _label('Spent', labelColor),
        const SizedBox(width: 12),
        _dot(onGradient ? AppColors.warning : AppColors.error),
        _label('Over', labelColor),
      ],
    );
  }

  Widget _dot(Color color) => Container(
        width: 9,
        height: 9,
        margin: const EdgeInsets.only(right: 5),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
      );

  Widget _label(String text, Color color) =>
      Text(text, style: AppTextStyles.caption.copyWith(color: color));
}
