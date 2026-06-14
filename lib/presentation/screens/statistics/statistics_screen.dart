import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../providers/statistics_provider.dart';
import '../../widgets/loading_overlay.dart';

class StatisticsScreen extends ConsumerWidget {
  const StatisticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(statisticsProvider);
    final period = ref.watch(statsPeriodProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(child: _buildHeader(context, ref, period, stats)),
            SliverToBoxAdapter(child: _TotalCard(total: stats.totalAmount)),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
            SliverToBoxAdapter(child: _BarChartSection(stats: stats, period: period)),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
            SliverToBoxAdapter(child: _SpendingDetailsSection(stats: stats)),
            const SliverToBoxAdapter(child: SizedBox(height: 100)),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    WidgetRef ref,
    StatsPeriod period,
    StatisticsData stats,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('Statistic', style: AppTextStyles.displayMedium),
          _PeriodDropdown(selected: period, onChanged: (p) => ref.read(statsPeriodProvider.notifier).state = p),
        ],
      ),
    );
  }
}

class _TotalCard extends StatelessWidget {
  final double total;

  const _TotalCard({required this.total});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: AppColors.primaryGradient,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.3),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Total expense',
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 13),
                  ),
                  const SizedBox(height: 4),
                  Text(CurrencyFormatter.format(total), style: AppTextStyles.amount),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.more_horiz_rounded, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}

class _PeriodDropdown extends StatelessWidget {
  final StatsPeriod selected;
  final ValueChanged<StatsPeriod> onChanged;

  const _PeriodDropdown({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: DropdownButton<StatsPeriod>(
        value: selected,
        underline: const SizedBox.shrink(),
        isDense: true,
        icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
        style: AppTextStyles.labelLarge,
        items: const [
          DropdownMenuItem(value: StatsPeriod.week, child: Text('Week')),
          DropdownMenuItem(value: StatsPeriod.month, child: Text('Month')),
          DropdownMenuItem(value: StatsPeriod.year, child: Text('Year')),
        ],
        onChanged: (p) => p != null ? onChanged(p) : null,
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
    final chartMax = maxY > 0 ? maxY * 1.25 : 100;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 20, 20, 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Expense Breakdown', style: AppTextStyles.headlineSmall),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        'Limit ${CurrencyFormatter.format((chartMax * 0.9).toDouble())} / ${period.name}',
                        style: AppTextStyles.caption,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 180,
              child: RepaintBoundary(
                child: BarChart(
                  BarChartData(
                    maxY: chartMax as double,
                    barGroups: data.asMap().entries.map((entry) {
                      final d = entry.value;
                      final isMax = d.amount == maxY && maxY > 0;
                      return BarChartGroupData(
                        x: entry.key,
                        barRods: [
                          BarChartRodData(
                            toY: d.amount,
                            color: isMax ? AppColors.error : AppColors.primary.withValues(alpha: 0.7),
                            width: data.length > 8 ? 14 : 22,
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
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
                        getTooltipItem: (group, _, rod, idx) => BarTooltipItem(
                          CurrencyFormatter.format(rod.toY),
                          const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 12),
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
    return Container(
      height: 180,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 8, offset: const Offset(0, 2))],
      ),
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: RepaintBoundary(
              child: PieChart(
                PieChartData(
                  sections: stats.categoryStats.map((cs) {
                    return PieChartSectionData(
                      color: cs.category.color,
                      value: cs.amount,
                      title: '${cs.percentage.toStringAsFixed(0)}%',
                      radius: 60,
                      titleStyle: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    );
                  }).toList(),
                  centerSpaceRadius: 32,
                  sectionsSpace: 2,
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: stats.categoryStats.take(4).map((cs) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(color: cs.category.color, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${cs.percentage.toStringAsFixed(0)}%',
                      style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              );
            }).toList(),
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
        childAspectRatio: 2.2,
      ),
      itemCount: stats.categoryStats.length,
      itemBuilder: (_, i) {
        final cs = stats.categoryStats[i];
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 6, offset: const Offset(0, 2))],
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(color: cs.category.lightColor, borderRadius: BorderRadius.circular(10)),
                child: Icon(cs.category.icon, color: cs.category.color, size: 16),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(cs.category.displayName, style: AppTextStyles.labelMedium, overflow: TextOverflow.ellipsis),
                    Text(
                      CurrencyFormatter.formatNegative(cs.amount),
                      style: AppTextStyles.labelLarge.copyWith(color: AppColors.error, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
