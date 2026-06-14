import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/habit_type.dart';
import '../../providers/habit_provider.dart';

const double _kRadius = 8;

/// A single horizontal bar split into good / neutral / bad proportions.
class HabitStackedBar extends StatelessWidget {
  final HabitBreakdown breakdown;
  final double height;

  const HabitStackedBar({super.key, required this.breakdown, this.height = 10});

  @override
  Widget build(BuildContext context) {
    final segments = <(HabitType, double)>[
      (HabitType.good, breakdown.good),
      (HabitType.neutral, breakdown.neutral),
      (HabitType.bad, breakdown.bad),
    ].where((s) => s.$2 > 0).toList();

    return ClipRRect(
      borderRadius: BorderRadius.circular(_kRadius),
      child: SizedBox(
        height: height,
        child: breakdown.isEmpty
            ? Container(color: AppColors.surfaceVariant)
            : Row(
                children: segments
                    .map((s) => Expanded(
                          flex: (s.$2 * 1000).round().clamp(1, 1 << 30),
                          child: Container(color: s.$1.color),
                        ))
                    .toList(),
              ),
      ),
    );
  }
}

/// Card summarizing good vs bad spending for a period. Reusable on Home and
/// anywhere a habit summary is needed.
class HabitReportCard extends StatelessWidget {
  final String title;
  final String periodLabel;
  final HabitBreakdown breakdown;
  final VoidCallback? onTap;

  const HabitReportCard({
    super.key,
    required this.title,
    required this.periodLabel,
    required this.breakdown,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(_kRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(_kRadius),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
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
                    child: Text(periodLabel,
                        style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary)),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              HabitStackedBar(breakdown: breakdown),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _HabitStat(
                      type: HabitType.good,
                      amount: breakdown.good,
                      fraction: breakdown.fractionOf(HabitType.good),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _HabitStat(
                      type: HabitType.bad,
                      amount: breakdown.bad,
                      fraction: breakdown.fractionOf(HabitType.bad),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _InsightBanner(breakdown: breakdown),
            ],
          ),
        ),
      ),
    );
  }
}

class _HabitStat extends StatelessWidget {
  final HabitType type;
  final double amount;
  final double fraction;

  const _HabitStat({required this.type, required this.amount, required this.fraction});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: type.lightColor,
        borderRadius: BorderRadius.circular(_kRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(type.icon, size: 16, color: type.color),
              const SizedBox(width: 6),
              Text(
                type.label,
                style: AppTextStyles.caption.copyWith(
                  color: type.color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            CurrencyFormatter.format(amount),
            style: AppTextStyles.amountSmall.copyWith(color: type.color, fontSize: 18),
          ),
          Text(
            '${(fraction * 100).toStringAsFixed(0)}% of spend',
            style: AppTextStyles.caption,
          ),
        ],
      ),
    );
  }
}

class _InsightBanner extends StatelessWidget {
  final HabitBreakdown breakdown;

  const _InsightBanner({required this.breakdown});

  @override
  Widget build(BuildContext context) {
    final isBadHeavy = breakdown.fractionOf(HabitType.bad) >= 0.25;
    final color = breakdown.bad <= 0
        ? AppColors.success
        : (isBadHeavy ? AppColors.error : AppColors.warning);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(_kRadius),
      ),
      child: Row(
        children: [
          Icon(
            breakdown.bad <= 0 ? Icons.verified_rounded : Icons.lightbulb_rounded,
            size: 16,
            color: color,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              breakdown.insight,
              style: AppTextStyles.bodySmall.copyWith(color: color, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}
