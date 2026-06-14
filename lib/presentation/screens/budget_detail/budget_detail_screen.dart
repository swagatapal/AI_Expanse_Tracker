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
/// "View all". The user can page back through previous months.
class BudgetDetailScreen extends ConsumerStatefulWidget {
  const BudgetDetailScreen({super.key});

  @override
  ConsumerState<BudgetDetailScreen> createState() => _BudgetDetailScreenState();
}

class _BudgetDetailScreenState extends ConsumerState<BudgetDetailScreen> {
  late DateTime _month;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
  }

  void _shiftMonth(int delta) {
    setState(() => _month = DateTime(_month.year, _month.month + delta));
  }

  @override
  Widget build(BuildContext context) {
    final tracking = ref.watch(budgetTrackingForMonthProvider(_month));
    final earliest = ref.watch(earliestExpenseMonthProvider);
    final now = DateTime.now();
    final currentMonth = DateTime(now.year, now.month);

    final canGoPrev = _month.isAfter(earliest);
    final canGoNext = _month.isBefore(currentMonth);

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
                _MonthSwitcher(
                  month: _month,
                  canGoPrev: canGoPrev,
                  canGoNext: canGoNext,
                  onPrev: () => _shiftMonth(-1),
                  onNext: () => _shiftMonth(1),
                ),
                const SizedBox(height: 12),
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

class _MonthSwitcher extends StatelessWidget {
  final DateTime month;
  final bool canGoPrev;
  final bool canGoNext;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  const _MonthSwitcher({
    required this.month,
    required this.canGoPrev,
    required this.canGoNext,
    required this.onPrev,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(_kRadius),
        boxShadow: [
          BoxShadow(color: AppColors.shadow, blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: Row(
        children: [
          _ArrowButton(
            icon: Icons.chevron_left_rounded,
            enabled: canGoPrev,
            onTap: onPrev,
          ),
          Expanded(
            child: Center(
              child: Text(
                DateFormatter.formatMonthYear(month),
                style: AppTextStyles.headlineSmall,
              ),
            ),
          ),
          _ArrowButton(
            icon: Icons.chevron_right_rounded,
            enabled: canGoNext,
            onTap: onNext,
          ),
        ],
      ),
    );
  }
}

class _ArrowButton extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  const _ArrowButton({required this.icon, required this.enabled, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(_kRadius),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(_kRadius),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Icon(
            icon,
            size: 26,
            color: enabled ? AppColors.primary : AppColors.textLight,
          ),
        ),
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
    final current = tracking.isCurrentMonth;

    return Row(
      children: [
        Expanded(
          child: _StatBox(
            label: current ? 'Spent so far' : 'Total spent',
            value: CurrencyFormatter.format(spent),
            color: isOver ? AppColors.error : AppColors.primary,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatBox(
            label: current ? 'Budget so far' : 'Monthly budget',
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
    if (tracking.days.isEmpty) {
      return _EmptyMonthCard();
    }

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

class _EmptyMonthCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(_kRadius),
        boxShadow: [
          BoxShadow(color: AppColors.shadow, blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: Center(
        child: Column(
          children: [
            const Icon(Icons.event_busy_rounded, color: AppColors.textLight, size: 28),
            const SizedBox(height: 8),
            Text('No data for this month', style: AppTextStyles.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _DayList extends StatelessWidget {
  final BudgetTracking tracking;

  const _DayList({required this.tracking});

  @override
  Widget build(BuildContext context) {
    if (tracking.days.isEmpty) return const SizedBox.shrink();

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
