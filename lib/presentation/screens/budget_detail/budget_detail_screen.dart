import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../providers/budget_provider.dart';
import '../../widgets/budget_bar_chart.dart';
import '../../widgets/loading_overlay.dart';

const double _kRadius = 8;

/// Full-month daily budget vs spend, reached from the home summary card's
/// "View all".
class BudgetDetailScreen extends ConsumerWidget {
  const BudgetDetailScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tracking = ref.watch(budgetTrackingProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Daily Budget'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: !tracking.hasBudget
          ? const EmptyState(
              icon: Icons.account_balance_wallet_outlined,
              title: 'No budget set',
              subtitle: 'Add a monthly budget in Settings to track daily spending.',
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
              children: [
                Text(DateFormatter.formatMonthYear(DateTime.now()), style: AppTextStyles.headlineLarge),
                const SizedBox(height: 2),
                Text(
                  'Daily allowance ${CurrencyFormatter.format(tracking.dailyBudget)} '
                  '(${CurrencyFormatter.format(tracking.monthlyBudget)}/mo)',
                  style: AppTextStyles.bodySmall,
                ),
                const SizedBox(height: 16),
                _SummaryRow(tracking: tracking),
                const SizedBox(height: 16),
                _ChartCard(tracking: tracking),
                const SizedBox(height: 16),
                _DayList(tracking: tracking),
              ],
            ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final BudgetTracking tracking;

  const _SummaryRow({required this.tracking});

  @override
  Widget build(BuildContext context) {
    final spent = tracking.days.fold(0.0, (s, d) => s + d.expense);
    final allowed = tracking.dailyBudget * tracking.days.length;
    final isOver = spent > allowed;

    return Row(
      children: [
        Expanded(
          child: _StatBox(
            label: 'Spent so far',
            value: CurrencyFormatter.format(spent),
            color: isOver ? AppColors.error : AppColors.primary,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatBox(
            label: 'Budget so far',
            value: CurrencyFormatter.format(allowed),
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatBox(
            label: 'Over-budget days',
            value: '${tracking.overBudgetDays}',
            color: tracking.overBudgetDays > 0 ? AppColors.error : AppColors.success,
          ),
        ),
      ],
    );
  }
}

class _StatBox extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatBox({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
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
          Text(label, style: AppTextStyles.caption, maxLines: 2, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 6),
          Text(
            value,
            style: AppTextStyles.labelLarge.copyWith(color: color, fontSize: 16),
          ),
        ],
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  final BudgetTracking tracking;

  const _ChartCard({required this.tracking});

  @override
  Widget build(BuildContext context) {
    // Give each day enough width to stay readable, and scroll horizontally.
    final chartWidth = (tracking.days.length * 42).toDouble();
    final viewportWidth = MediaQuery.of(context).size.width - 64;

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
          Text('Daily spend vs budget', style: AppTextStyles.headlineSmall),
          const SizedBox(height: 4),
          const BudgetBarLegend(),
          const SizedBox(height: 16),
          SizedBox(
            height: 220,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: SizedBox(
                width: chartWidth < viewportWidth ? viewportWidth : chartWidth,
                child: BudgetBarChart(points: tracking.days),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DayList extends StatelessWidget {
  final BudgetTracking tracking;

  const _DayList({required this.tracking});

  @override
  Widget build(BuildContext context) {
    // Most recent first.
    final days = tracking.days.reversed.toList();

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(_kRadius),
        boxShadow: [
          BoxShadow(color: AppColors.shadow, blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        children: [
          for (var i = 0; i < days.length; i++) ...[
            _DayRow(point: days[i]),
            if (i < days.length - 1) const Divider(height: 1, indent: 16, endIndent: 16),
          ],
        ],
      ),
    );
  }
}

class _DayRow extends StatelessWidget {
  final DailyBudgetPoint point;

  const _DayRow({required this.point});

  @override
  Widget build(BuildContext context) {
    final isOver = point.isOver;
    final color = isOver ? AppColors.error : AppColors.success;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(_kRadius),
            ),
            child: Icon(
              isOver ? Icons.trending_up_rounded : Icons.check_rounded,
              color: color,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(DateFormatter.formatShort(point.date), style: AppTextStyles.labelLarge),
                const SizedBox(height: 2),
                Text(
                  isOver
                      ? 'Over by ${CurrencyFormatter.format(-point.remaining)}'
                      : 'Under by ${CurrencyFormatter.format(point.remaining)}',
                  style: AppTextStyles.caption.copyWith(color: color),
                ),
              ],
            ),
          ),
          Text(
            CurrencyFormatter.format(point.expense),
            style: AppTextStyles.labelLarge.copyWith(
              color: isOver ? AppColors.error : AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
