import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/utils/app_icons.dart';
import '../../../core/utils/habit_type.dart';
import '../../../data/models/category_model.dart';
import '../../../data/models/subcategory_model.dart';
import '../../../providers/category_provider.dart';
import '../../widgets/loading_overlay.dart';

const double _kRadius = 8;

/// Editor result for a category.
typedef CategoryDraft = ({String name, int color, String iconKey});

/// Editor result for a subcategory.
typedef SubcategoryDraft = ({String name, HabitType habit, String iconKey});

class ManageCategoriesScreen extends ConsumerWidget {
  const ManageCategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(categoryListProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Categories'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _editCategory(context, ref, null),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Category'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(_kRadius)),
      ),
      body: categories.isEmpty
          ? const Center(child: InlineLoader())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
              children: [
                Text(
                  'Organize spending into categories and subcategories. Tag each '
                  'subcategory as a good, neutral or bad habit to power your reports.',
                  style: AppTextStyles.bodySmall,
                ),
                const SizedBox(height: 16),
                for (final cat in categories) _CategoryTile(category: cat),
              ],
            ),
    );
  }
}

class _CategoryTile extends ConsumerWidget {
  final CategoryModel category;

  const _CategoryTile({required this.category});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subs = ref.watch(subcategoriesForCategoryProvider(category.id));

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(_kRadius),
        boxShadow: [
          BoxShadow(color: AppColors.shadow, blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          shape: const RoundedRectangleBorder(),
          tilePadding: const EdgeInsets.symmetric(horizontal: 14),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
          leading: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: category.lightColor,
              borderRadius: BorderRadius.circular(_kRadius),
            ),
            child: Icon(category.icon, color: category.color, size: 20),
          ),
          title: Text(category.name, style: AppTextStyles.headlineSmall),
          subtitle: Text('${subs.length} subcategories', style: AppTextStyles.caption),
          trailing: _MenuButton(
            onEdit: () => _editCategory(context, ref, category),
            onDelete: () => _deleteCategory(context, ref, category),
          ),
          children: [
            ...subs.map((sub) => _SubcategoryRow(category: category, sub: sub)),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => _editSubcategory(context, ref, category, null),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Add subcategory'),
                style: TextButton.styleFrom(foregroundColor: AppColors.primary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SubcategoryRow extends ConsumerWidget {
  final CategoryModel category;
  final SubcategoryModel sub;

  const _SubcategoryRow({required this.category, required this.sub});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(_kRadius),
            ),
            child: Icon(sub.icon, size: 16, color: AppColors.textSecondary),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(sub.name, style: AppTextStyles.bodyMedium)),
          _HabitBadge(habit: sub.habitType),
          _MenuButton(
            compact: true,
            onEdit: () => _editSubcategory(context, ref, category, sub),
            onDelete: () => ref.read(subcategoryProvider.notifier).remove(sub.id),
          ),
        ],
      ),
    );
  }
}

class _HabitBadge extends StatelessWidget {
  final HabitType habit;

  const _HabitBadge({required this.habit});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: habit.lightColor,
        borderRadius: BorderRadius.circular(_kRadius),
      ),
      child: Text(
        habit.shortLabel,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: habit.color),
      ),
    );
  }
}

class _MenuButton extends StatelessWidget {
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final bool compact;

  const _MenuButton({required this.onEdit, required this.onDelete, this.compact = false});

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      icon: Icon(Icons.more_vert_rounded, size: compact ? 18 : 22, color: AppColors.textSecondary),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(_kRadius)),
      onSelected: (v) => v == 'edit' ? onEdit() : onDelete(),
      itemBuilder: (_) => const [
        PopupMenuItem(value: 'edit', child: Text('Edit')),
        PopupMenuItem(value: 'delete', child: Text('Delete')),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Actions
// ---------------------------------------------------------------------------

Future<void> _editCategory(BuildContext context, WidgetRef ref, CategoryModel? existing) async {
  final result = await showModalBottomSheet<CategoryDraft>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _CategoryEditorSheet(existing: existing),
  );
  if (result == null) return;
  final notifier = ref.read(categoryProvider.notifier);
  if (existing == null) {
    await notifier.add(name: result.name, colorValue: result.color, iconKey: result.iconKey);
  } else {
    await notifier.update(existing.copyWith(
      name: result.name,
      colorValue: result.color,
      iconKey: result.iconKey,
    ));
  }
}

Future<void> _deleteCategory(BuildContext context, WidgetRef ref, CategoryModel category) async {
  final confirm = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(_kRadius)),
      title: const Text('Delete category'),
      content: Text(
        'Delete "${category.name}" and its subcategories? Existing expenses keep '
        'their record and are unaffected.',
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: TextButton.styleFrom(foregroundColor: AppColors.error),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  if (confirm == true) {
    await ref.read(categoryProvider.notifier).remove(category.id);
  }
}

Future<void> _editSubcategory(
  BuildContext context,
  WidgetRef ref,
  CategoryModel category,
  SubcategoryModel? existing,
) async {
  final result = await showModalBottomSheet<SubcategoryDraft>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _SubcategoryEditorSheet(existing: existing),
  );
  if (result == null) return;
  final notifier = ref.read(subcategoryProvider.notifier);
  if (existing == null) {
    await notifier.add(
      categoryId: category.id,
      name: result.name,
      habitType: result.habit,
      iconKey: result.iconKey,
    );
  } else {
    await notifier.update(existing.copyWith(
      name: result.name,
      habitType: result.habit,
      iconKey: result.iconKey,
    ));
  }
}

// ---------------------------------------------------------------------------
// Editor sheets
// ---------------------------------------------------------------------------

class _CategoryEditorSheet extends StatefulWidget {
  final CategoryModel? existing;

  const _CategoryEditorSheet({this.existing});

  @override
  State<_CategoryEditorSheet> createState() => _CategoryEditorSheetState();
}

class _CategoryEditorSheetState extends State<_CategoryEditorSheet> {
  late final TextEditingController _nameCtrl;
  late int _color;
  late String _iconKey;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _color = e?.colorValue ?? AppColors.palette.first.toARGB32();
    _iconKey = e?.iconKey ?? AppIcons.fallbackKey;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (_nameCtrl.text.trim().isEmpty) return;
    Navigator.pop<CategoryDraft>(
      context,
      (name: _nameCtrl.text.trim(), color: _color, iconKey: _iconKey),
    );
  }

  @override
  Widget build(BuildContext context) {
    return _EditorScaffold(
      title: widget.existing == null ? 'New Category' : 'Edit Category',
      accentColor: Color(_color),
      onSave: _submit,
      children: [
        _LabeledField(label: 'Name', controller: _nameCtrl, hint: 'e.g. Health'),
        const SizedBox(height: 20),
        Text('Color', style: AppTextStyles.labelLarge),
        const SizedBox(height: 10),
        _ColorPicker(
          selected: _color,
          onChanged: (c) => setState(() => _color = c),
        ),
        const SizedBox(height: 20),
        Text('Icon', style: AppTextStyles.labelLarge),
        const SizedBox(height: 10),
        _IconPicker(
          selectedKey: _iconKey,
          color: Color(_color),
          onChanged: (k) => setState(() => _iconKey = k),
        ),
      ],
    );
  }
}

class _SubcategoryEditorSheet extends StatefulWidget {
  final SubcategoryModel? existing;

  const _SubcategoryEditorSheet({this.existing});

  @override
  State<_SubcategoryEditorSheet> createState() => _SubcategoryEditorSheetState();
}

class _SubcategoryEditorSheetState extends State<_SubcategoryEditorSheet> {
  late final TextEditingController _nameCtrl;
  late HabitType _habit;
  late String _iconKey;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _habit = e?.habitType ?? HabitType.neutral;
    _iconKey = e?.iconKey ?? AppIcons.fallbackKey;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (_nameCtrl.text.trim().isEmpty) return;
    Navigator.pop<SubcategoryDraft>(
      context,
      (name: _nameCtrl.text.trim(), habit: _habit, iconKey: _iconKey),
    );
  }

  @override
  Widget build(BuildContext context) {
    return _EditorScaffold(
      title: widget.existing == null ? 'New Subcategory' : 'Edit Subcategory',
      accentColor: _habit.color,
      onSave: _submit,
      children: [
        _LabeledField(label: 'Name', controller: _nameCtrl, hint: 'e.g. Smoking'),
        const SizedBox(height: 20),
        Text('Habit type', style: AppTextStyles.labelLarge),
        const SizedBox(height: 4),
        Text('Used to split your spending into good vs bad habit reports.',
            style: AppTextStyles.caption),
        const SizedBox(height: 10),
        _HabitPicker(selected: _habit, onChanged: (h) => setState(() => _habit = h)),
        const SizedBox(height: 20),
        Text('Icon', style: AppTextStyles.labelLarge),
        const SizedBox(height: 10),
        _IconPicker(
          selectedKey: _iconKey,
          color: _habit.color,
          onChanged: (k) => setState(() => _iconKey = k),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Shared editor pieces
// ---------------------------------------------------------------------------

class _EditorScaffold extends StatelessWidget {
  final String title;
  final Color accentColor;
  final VoidCallback onSave;
  final List<Widget> children;

  const _EditorScaffold({
    required this.title,
    required this.accentColor,
    required this.onSave,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.divider,
                    borderRadius: BorderRadius.circular(_kRadius),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(title, style: AppTextStyles.headlineLarge),
              const SizedBox(height: 20),
              ...children,
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: onSave,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accentColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(_kRadius)),
                  ),
                  child: const Text('Save', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LabeledField extends StatelessWidget {
  final String label;
  final String hint;
  final TextEditingController controller;

  const _LabeledField({required this.label, required this.hint, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.labelLarge),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          textCapitalization: TextCapitalization.words,
          style: AppTextStyles.bodyLarge,
          decoration: InputDecoration(
            hintText: hint,
            filled: true,
            fillColor: AppColors.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(_kRadius),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ],
    );
  }
}

class _ColorPicker extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onChanged;

  const _ColorPicker({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: AppColors.palette.map((color) {
        final value = color.toARGB32();
        final isSelected = value == selected;
        return GestureDetector(
          onTap: () => onChanged(value),
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(_kRadius),
              border: Border.all(
                color: isSelected ? AppColors.textPrimary : Colors.transparent,
                width: 2.5,
              ),
            ),
            child: isSelected ? const Icon(Icons.check_rounded, color: Colors.white, size: 18) : null,
          ),
        );
      }).toList(),
    );
  }
}

class _IconPicker extends StatelessWidget {
  final String selectedKey;
  final Color color;
  final ValueChanged<String> onChanged;

  const _IconPicker({required this.selectedKey, required this.color, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 132,
      child: GridView.count(
        crossAxisCount: 6,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        children: AppIcons.all.map((entry) {
          final isSelected = entry.key == selectedKey;
          return GestureDetector(
            onTap: () => onChanged(entry.key),
            child: Container(
              decoration: BoxDecoration(
                color: isSelected ? color : AppColors.surface,
                borderRadius: BorderRadius.circular(_kRadius),
                border: Border.all(
                  color: isSelected ? color : AppColors.divider,
                  width: 1.5,
                ),
              ),
              child: Icon(
                entry.value,
                size: 20,
                color: isSelected ? Colors.white : AppColors.textSecondary,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _HabitPicker extends StatelessWidget {
  final HabitType selected;
  final ValueChanged<HabitType> onChanged;

  const _HabitPicker({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: HabitType.values.map((habit) {
        final isSelected = habit == selected;
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => onChanged(habit),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: isSelected ? habit.color : habit.lightColor,
                  borderRadius: BorderRadius.circular(_kRadius),
                ),
                child: Column(
                  children: [
                    Icon(habit.icon, size: 20, color: isSelected ? Colors.white : habit.color),
                    const SizedBox(height: 4),
                    Text(
                      habit.shortLabel,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isSelected ? Colors.white : habit.color,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
