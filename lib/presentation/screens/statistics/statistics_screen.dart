import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../providers/habit_provider.dart';
import '../../../providers/statistics_provider.dart';
import '../../widgets/app_header.dart';
import '../../widgets/habit_report_card.dart';
import '../../widgets/loading_overlay.dart';

/// Single source of truth for the corner radius used across this screen.
const double _kRadius = 8;

class StatisticsScreen extends ConsumerWidget {
  const StatisticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(statisticsProvider);
    final period = ref.watch(statsPeriodProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                const SliverToBoxAdapter(child: SizedBox(height: 20)),
                SliverToBoxAdapter(child: _TotalCard(total: stats.totalAmount, period: period)),
                const SliverToBoxAdapter(child: SizedBox(height: 16)),
                SliverToBoxAdapter(
                  child: _PeriodSelector(
                    selected: period,
                    onChanged: (p) => ref.read(statsPeriodProvider.notifier).state = p,
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 24)),
                SliverToBoxAdapter(child: _BarChartSection(stats: stats, period: period)),
                const SliverToBoxAdapter(child: SizedBox(height: 24)),
                SliverToBoxAdapter(child: _HabitSection(stats: stats, period: period)),
                const SliverToBoxAdapter(child: SizedBox(height: 24)),
                SliverToBoxAdapter(child: _SpendingDetailsSection(stats: stats)),
                const SliverToBoxAdapter(child: SizedBox(height: 100)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return AppHeader(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Statistics',
                  style: AppTextStyles.displayMedium.copyWith(color: Colors.white),
                ),
                const SizedBox(height: 2),
                Text(
                  'Track where your money goes',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 12),
                ),
              ],
            ),
          ),
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(_kRadius),
            ),
            child: const Icon(Icons.tune_rounded, color: Colors.white, size: 20),
          ),
        ],
      ),
    );
  }
}

class _TotalCard extends StatelessWidget {
  final double total;
  final StatsPeriod period;

  const _TotalCard({required this.total, required this.period});

  String get _periodLabel {
    switch (period) {
      case StatsPeriod.week:
        return 'this week';
      case StatsPeriod.month:
        return 'this month';
      case StatsPeriod.year:
        return 'this year';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: AppColors.primaryGradient,
          borderRadius: BorderRadius.circular(_kRadius),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.35),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(_kRadius),
                  ),
                  child: const Icon(Icons.account_balance_wallet_rounded,
                      color: Colors.white, size: 18),
                ),
                const SizedBox(width: 10),
                Text(
                  'Total expense',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(_kRadius),
                  ),
                  child: Text(
                    _periodLabel,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(CurrencyFormatter.format(total), style: AppTextStyles.amount),
          ],
        ),
      ),
    );
  }
}

class _PeriodSelector extends StatelessWidget {
  final StatsPeriod selected;
  final ValueChanged<StatsPeriod> onChanged;

  const _PeriodSelector({required this.selected, required this.onChanged});

  static const _options = [
    (StatsPeriod.week, 'Week'),
    (StatsPeriod.month, 'Month'),
    (StatsPeriod.year, 'Year'),
  ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(_kRadius),
          boxShadow: [
            BoxShadow(color: AppColors.shadow, blurRadius: 8, offset: const Offset(0, 2)),
          ],
        ),
        child: Row(
          children: _options.map((opt) {
            final isSelected = opt.$1 == selected;
            return Expanded(
              child: GestureDetector(
                onTap: () => onChanged(opt.$1),
                behavior: HitTestBehavior.opaque,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOut,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    gradient: isSelected ? AppColors.primaryGradient : null,
                    borderRadius: BorderRadius.circular(_kRadius),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    opt.$2,
                    style: AppTextStyles.labelLarge.copyWith(
                      color: isSelected ? Colors.white : AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

class _BarChartSection extends StatelessWidget {
  final StatisticsData stats;
  final StatsPeriod period;

  const _BarChartSection({required this.stats, required this.period});

  @override
  Widget build(BuildContext context) {
    final data = stats.weeklyData;
    if (data.isEmpty) return const SizedBox.shrink();

    final maxY = data.fold(0.0, (m, d) => d.amount > m ? d.amount : m);
    final double chartMax = maxY > 0 ? maxY * 1.25 : 100.0;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 20, 20, 16),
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
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Expense Breakdown', style: AppTextStyles.headlineSmall),
                        const SizedBox(height: 4),
                        Text(
                          'Limit ${CurrencyFormatter.format((chartMax * 0.9).toDouble())} / ${period.name}',
                          style: AppTextStyles.caption,
                        ),
                      ],
                    ),
                  ),
                  _LegendDot(color: AppColors.primary.withValues(alpha: 0.7), label: 'Spent'),
                  const SizedBox(width: 12),
                  _LegendDot(color: AppColors.error, label: 'Peak'),
                ],
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 180,
              child: RepaintBoundary(
                child: BarChart(
                  BarChartData(
                    maxY: chartMax,
                    barGroups: data.asMap().entries.map((entry) {
                      final d = entry.value;
                      final isMax = d.amount == maxY && maxY > 0;
                      return BarChartGroupData(
                        x: entry.key,
                        barRods: [
                          BarChartRodData(
                            toY: d.amount,
                            gradient: isMax
                                ? const LinearGradient(
                                    colors: [Color(0xFFFF7B7B), AppColors.error],
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                  )
                                : LinearGradient(
                                    colors: [
                                      AppColors.primaryLight,
                                      AppColors.primary.withValues(alpha: 0.7),
                                    ],
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                  ),
                            width: data.length > 8 ? 14 : 22,
                            borderRadius: BorderRadius.circular(_kRadius),
                            backDrawRodData: BackgroundBarChartRodData(
                              show: true,
                              toY: chartMax,
                              color: AppColors.surfaceVariant,
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      horizontalInterval: chartMax / 4,
                      getDrawingHorizontalLine: (value) => const FlLine(
                        color: AppColors.divider,
                        strokeWidth: 1,
                      ),
                    ),
                    borderData: FlBorderData(show: false),
                    titlesData: FlTitlesData(
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 52,
                          interval: chartMax / 4,
                          getTitlesWidget: (value, _) => Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: Text(
                              CurrencyFormatter.formatCompact(value),
                              style: AppTextStyles.caption,
                            ),
                          ),
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (value, _) {
                            final i = value.toInt();
                            if (i < 0 || i >= data.length) return const SizedBox.shrink();
                            return Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(data[i].label, style: AppTextStyles.caption),
                            );
                          },
                        ),
                      ),
                      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    ),
                    barTouchData: BarTouchData(
                      touchTooltipData: BarTouchTooltipData(
                        getTooltipColor: (_) => AppColors.textPrimary,
                        tooltipRoundedRadius: _kRadius,
                        getTooltipItem: (group, _, rod, idx) => BarTooltipItem(
                          CurrencyFormatter.format(rod.toY),
                          const TextStyle(
                              color: Colors.white, fontWeight: FontWeight.w600, fontSize: 12),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
        ),
        const SizedBox(width: 5),
        Text(label, style: AppTextStyles.caption),
      ],
    );
  }
}

class _HabitSection extends StatelessWidget {
  final StatisticsData stats;
  final StatsPeriod period;

  const _HabitSection({required this.stats, required this.period});

  String get _periodLabel {
    switch (period) {
      case StatsPeriod.week:
        return 'This week';
      case StatsPeriod.month:
        return 'This month';
      case StatsPeriod.year:
        return 'This year';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (stats.habitBreakdown.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Good vs Bad Habits', style: AppTextStyles.headlineLarge),
          const SizedBox(height: 2),
          Text(
            'Where your money helps you — and where it hurts.',
            style: AppTextStyles.bodySmall,
          ),
          const SizedBox(height: 16),
          HabitReportCard(
            title: 'Habit Breakdown',
            periodLabel: _periodLabel,
            breakdown: stats.habitBreakdown,
          ),
          if (stats.topBadHabits.isNotEmpty) ...[
            const SizedBox(height: 16),
            _TopBadHabits(items: stats.topBadHabits),
          ],
        ],
      ),
    );
  }
}

class _TopBadHabits extends StatelessWidget {
  final List<SubcategorySpend> items;

  const _TopBadHabits({required this.items});

  @override
  Widget build(BuildContext context) {
    final top = items.take(4).toList();
    final maxAmount = top.first.amount;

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
              const Icon(Icons.trending_down_rounded, size: 18, color: AppColors.error),
              const SizedBox(width: 8),
              Text('Top bad-habit spending', style: AppTextStyles.headlineSmall),
            ],
          ),
          const SizedBox(height: 14),
          for (final item in top) ...[
            Row(
              children: [
                Expanded(
                  child: Text(item.name,
                      style: AppTextStyles.labelLarge, overflow: TextOverflow.ellipsis),
                ),
                Text(
                  CurrencyFormatter.format(item.amount),
                  style: AppTextStyles.labelLarge.copyWith(color: AppColors.error),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(_kRadius),
              child: LinearProgressIndicator(
                value: maxAmount > 0 ? (item.amount / maxAmount).clamp(0.05, 1.0) : 0,
                minHeight: 6,
                backgroundColor: AppColors.surfaceVariant,
                valueColor: const AlwaysStoppedAnimation(AppColors.error),
              ),
            ),
            const SizedBox(height: 14),
          ],
        ],
      ),
    );
  }
}

class _SpendingDetailsSection extends StatelessWidget {
  final StatisticsData stats;

  const _SpendingDetailsSection({required this.stats});

  @override
  Widget build(BuildContext context) {
    if (stats.categoryStats.isEmpty) {
      return const EmptyState(
        icon: Icons.pie_chart_rounded,
        title: 'No data yet',
        subtitle: 'Add expenses to see your spending breakdown',
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Spending Details', style: AppTextStyles.headlineLarge),
          const SizedBox(height: 2),
          Text(
            'Expenses are divided into ${stats.categoryStats.length} categories',
            style: AppTextStyles.bodySmall,
          ),
          const SizedBox(height: 16),
          _DonutChart(stats: stats),
          const SizedBox(height: 20),
          _CategoryGrid(stats: stats),
        ],
      ),
    );
  }
}

class _DonutChart extends StatelessWidget {
  final StatisticsData stats;

  const _DonutChart({required this.stats});

  @override
  Widget build(BuildContext context) {
    final top = stats.categoryStats.first;
    return Container(
      height: 184,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(_kRadius),
        boxShadow: [
          BoxShadow(color: AppColors.shadow, blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            flex: 5,
            child: Stack(
              alignment: Alignment.center,
              children: [
                RepaintBoundary(
                  child: PieChart(
                    PieChartData(
                      sections: stats.categoryStats.map((cs) {
                        return PieChartSectionData(
                          color: cs.color,
                          value: cs.amount,
                          title: '',
                          radius: 26,
                        );
                      }).toList(),
                      centerSpaceRadius: 44,
                      sectionsSpace: 3,
                    ),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${top.percentage.toStringAsFixed(0)}%',
                      style: AppTextStyles.amountSmall,
                    ),
                    Text(
                      top.name,
                      style: AppTextStyles.caption,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            flex: 5,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: stats.categoryStats.take(4).map((cs) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: cs.color,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          cs.name,
                          style: AppTextStyles.labelMedium,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${cs.percentage.toStringAsFixed(0)}%',
                        style: AppTextStyles.caption.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryGrid extends StatelessWidget {
  final StatisticsData stats;

  const _CategoryGrid({required this.stats});

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.5,
      ),
      itemCount: stats.categoryStats.length,
      itemBuilder: (_, i) {
        final cs = stats.categoryStats[i];
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(_kRadius),
            boxShadow: [
              BoxShadow(color: AppColors.shadow, blurRadius: 6, offset: const Offset(0, 2)),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: cs.color.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(_kRadius),
                    ),
                    child: Icon(cs.icon, color: cs.color, size: 18),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      cs.name,
                      style: AppTextStyles.labelMedium.copyWith(color: AppColors.textPrimary),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    '${cs.percentage.toStringAsFixed(0)}%',
                    style: AppTextStyles.caption.copyWith(
                      fontWeight: FontWeight.w700,
                      color: cs.color,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Text(
                CurrencyFormatter.formatNegative(cs.amount),
                style: AppTextStyles.labelLarge.copyWith(color: AppColors.error, fontSize: 15),
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(_kRadius),
                child: LinearProgressIndicator(
                  value: (cs.percentage / 100).clamp(0.0, 1.0),
                  minHeight: 5,
                  backgroundColor: AppColors.surfaceVariant,
                  valueColor: AlwaysStoppedAnimation(cs.color),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
