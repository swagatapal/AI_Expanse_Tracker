import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_text_styles.dart';
import '../../data/models/category_model.dart';
import '../../data/models/subcategory_model.dart';
import '../../providers/category_provider.dart';

const double _kRadius = 8;

/// Horizontal-wrapping selector backed by the dynamic categories in SQLite.
class CategorySelector extends ConsumerWidget {
  final String? selectedId;
  final ValueChanged<CategoryModel> onChanged;

  const CategorySelector({
    super.key,
    required this.selectedId,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(categoryListProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Category', style: AppTextStyles.labelLarge),
        const SizedBox(height: 12),
        if (categories.isEmpty)
          Text('No categories yet', style: AppTextStyles.bodySmall)
        else
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: categories.map((cat) {
              return _Chip(
                label: cat.name,
                icon: cat.icon,
                color: cat.color,
                isSelected: cat.id == selectedId,
                onTap: () => onChanged(cat),
              );
            }).toList(),
          ),
      ],
    );
  }
}

/// Selector for the subcategories of [categoryId]. Tapping the current
/// selection again clears it (passes `null`). Each chip hints its habit type
/// via a colored dot.
class SubcategorySelector extends ConsumerWidget {
  final String categoryId;
  final String? selectedId;
  final ValueChanged<SubcategoryModel?> onChanged;

  const SubcategorySelector({
    super.key,
    required this.categoryId,
    required this.selectedId,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subs = ref.watch(subcategoriesForCategoryProvider(categoryId));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('Subcategory', style: AppTextStyles.labelLarge),
            const SizedBox(width: 6),
            Text('(optional)', style: AppTextStyles.caption),
          ],
        ),
        const SizedBox(height: 12),
        if (subs.isEmpty)
          Text(
            'No subcategories here yet. Add some in Settings.',
            style: AppTextStyles.bodySmall,
          )
        else
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: subs.map((sub) {
              final isSelected = sub.id == selectedId;
              return _Chip(
                label: sub.name,
                icon: sub.icon,
                color: sub.habitType.color,
                isSelected: isSelected,
                trailingDotColor: sub.habitType.color,
                onTap: () => onChanged(isSelected ? null : sub),
              );
            }).toList(),
          ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool isSelected;
  final Color? trailingDotColor;
  final VoidCallback onTap;

  const _Chip({
    required this.label,
    required this.icon,
    required this.color,
    required this.isSelected,
    required this.onTap,
    this.trailingDotColor,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? color : color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(_kRadius),
          border: Border.all(
            color: isSelected ? color : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: isSelected ? Colors.white : color),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isSelected ? Colors.white : color,
              ),
            ),
            if (trailingDotColor != null) ...[
              const SizedBox(width: 6),
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: isSelected ? Colors.white : trailingDotColor,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
