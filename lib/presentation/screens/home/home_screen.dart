import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../data/models/expense_model.dart';
import '../../../providers/expense_provider.dart';
import '../../../providers/habit_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../widgets/expense_list_item.dart';
import '../../widgets/expense_summary_card.dart';
import '../../widgets/habit_report_card.dart';
import '../../widgets/loading_overlay.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expenseAsync = ref.watch(expenseProvider);
    final total = ref.watch(totalMonthlyExpenseProvider);
    final grouped = ref.watch(groupedExpensesProvider);
    final settings = ref.watch(settingsProvider);
    final userName = settings.userName.isNotEmpty ? settings.userName : 'User';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: expenseAsync.when(
          loading: () => const Center(child: InlineLoader()),
          error: (e, _) => Center(child: Text('Error: $e')),
          data: (_) => CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(child: _Header(userName: userName)),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                  child: ExpenseSummaryCard(
                    totalAmount: total,
                    monthlyBudget: settings.monthlyBudget,
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 8)),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                  child: _QuickActions(),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                  child: HabitReportCard(
                    title: 'Habit Report',
                    periodLabel: 'This month',
                    breakdown: ref.watch(monthHabitProvider),
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Text('Expense List', style: AppTextStyles.headlineLarge),
                ),
              ),
              if (grouped.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: EmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: 'No expenses yet',
                    subtitle: 'Tap + to record your first expense',
                  ),
                )
              else
                _GroupedList(grouped: grouped),
              const SliverToBoxAdapter(child: SizedBox(height: 100)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final String userName;

  const _Header({required this.userName});

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning,';
    if (h < 17) return 'Good afternoon,';
    return 'Good evening,';
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: Text(
                userName[0].toUpperCase(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_greeting, style: AppTextStyles.bodySmall),
                Text(
                  userName,
                  style: AppTextStyles.headlineMedium,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          _IconBtn(
            icon: Icons.document_scanner_outlined,
            onTap: (ctx) => ctx.push('/receipt-scanner'),
            tooltip: 'Scan Receipt',
          ),
          const SizedBox(width: 4),
          _IconBtn(
            icon: Icons.notifications_none_rounded,
            onTap: (ctx) {},
            tooltip: 'Notifications',
          ),
        ],
      ),
    );
  }
}

class _IconBtn extends StatelessWidget {
  final IconData icon;
  final void Function(BuildContext) onTap;
  final String tooltip;

  const _IconBtn({required this.icon, required this.onTap, required this.tooltip});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: () => onTap(context),
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 20, color: AppColors.textPrimary),
        ),
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _ActionTile(
            icon: Icons.add_rounded,
            label: 'Add Expense',
            color: AppColors.primary,
            onTap: () => context.push('/add-expense'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _ActionTile(
            icon: Icons.document_scanner_outlined,
            label: 'Scan Receipt',
            color: AppColors.accent,
            onTap: () => context.push('/receipt-scanner'),
          ),
        ),
      ],
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(6)),
              child: Icon(icon, color: Colors.white, size: 16),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GroupedList extends ConsumerWidget {
  final Map<String, List<ExpenseModel>> grouped;

  const _GroupedList({required this.grouped});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sortedKeys = grouped.keys.toList()..sort((a, b) => b.compareTo(a));

    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          final dateKey = sortedKeys[index];
          final dayExpenses = grouped[dateKey]!;
          final date = DateTime.parse(dateKey);
          final dayTotal = dayExpenses.fold(0.0, (s, e) => s + e.amount);

          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _DayHeader(date: date, total: dayTotal),
                const SizedBox(height: 6),
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    children: [
                      for (int i = 0; i < dayExpenses.length; i++) ...[
                        ExpenseListItem(
                          expense: dayExpenses[i],
                          onTap: () => context.push(
                            '/edit-expense/${dayExpenses[i].id}',
                            extra: dayExpenses[i],
                          ),
                          onDelete: () => ref
                              .read(expenseProvider.notifier)
                              .delete(dayExpenses[i].id),
                        ),
                        if (i < dayExpenses.length - 1)
                          const Divider(height: 1, indent: 68, endIndent: 16),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          );
        },
        childCount: sortedKeys.length,
      ),
    );
  }
}

class _DayHeader extends StatelessWidget {
  final DateTime date;
  final double total;

  const _DayHeader({required this.date, required this.total});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            DateFormatter.relativeDay(date),
            style: AppTextStyles.labelLarge.copyWith(color: AppColors.textSecondary),
          ),
          Text(
            CurrencyFormatter.formatNegative(total),
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.error,
            ),
          ),
        ],
      ),
    );
  }
}
