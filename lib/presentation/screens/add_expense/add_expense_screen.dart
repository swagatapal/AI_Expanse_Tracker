import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/habit_type.dart';
import '../../../data/models/category_model.dart';
import '../../../data/models/expense_model.dart';
import '../../../data/models/subcategory_model.dart';
import '../../../providers/category_provider.dart';
import '../../../providers/expense_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/category_selector.dart';
import '../../widgets/loading_overlay.dart';

/// Single source of truth for the corner radius used across this screen.
const double _kRadius = 8;

class AddExpenseScreen extends ConsumerStatefulWidget {
  final ExpenseModel? expense;
  final Map<String, dynamic>? initialData;

  const AddExpenseScreen({super.key, this.expense, this.initialData});

  @override
  ConsumerState<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends ConsumerState<AddExpenseScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _merchantCtrl;
  late final TextEditingController _amountCtrl;
  late final TextEditingController _notesCtrl;

  String? _categoryId;
  String? _subcategoryId;
  late DateTime _date;
  bool _isSaving = false;

  bool get _isEditing => widget.expense != null;

  @override
  void initState() {
    super.initState();
    final e = widget.expense;
    final init = widget.initialData;

    _merchantCtrl = TextEditingController(text: e?.merchantName ?? init?['merchantName'] ?? '');
    _amountCtrl = TextEditingController(
      text: e != null
          ? e.amount.toStringAsFixed(2)
          : (init?['amount'] != null ? (init!['amount'] as double).toStringAsFixed(2) : ''),
    );
    _notesCtrl = TextEditingController(text: e?.notes ?? '');
    _categoryId = e?.categoryId;
    _subcategoryId = e?.subcategoryId;
    _date = e?.date ??
        (init?['date'] != null ? DateTime.parse(init!['date'] as String) : DateTime.now());
  }

  @override
  void dispose() {
    _merchantCtrl.dispose();
    _amountCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  /// Resolve the effective selected category given current state, the scanner's
  /// suggested category name, or a sensible default (first category).
  CategoryModel? _resolveCategory(List<CategoryModel> categories) {
    if (categories.isEmpty) return null;
    if (_categoryId != null) {
      for (final c in categories) {
        if (c.id == _categoryId) return c;
      }
    }
    final suggested = widget.initialData?['category'] as String?;
    if (suggested != null) {
      for (final c in categories) {
        if (c.name.toLowerCase() == suggested.toLowerCase()) return c;
      }
    }
    return categories.first;
  }

  SubcategoryModel? _resolveSubcategory(List<SubcategoryModel> subs) {
    if (_subcategoryId == null) return null;
    for (final s in subs) {
      if (s.id == _subcategoryId) return s;
    }
    return null;
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: Theme.of(ctx).colorScheme.copyWith(primary: AppColors.primary),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save(CategoryModel category, SubcategoryModel? subcategory) async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    try {
      final amount = double.tryParse(_amountCtrl.text.replaceAll(',', '')) ?? 0;
      final notifier = ref.read(expenseProvider.notifier);
      final notes = _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim();

      if (_isEditing) {
        await notifier.edit(
          original: widget.expense!,
          merchantName: _merchantCtrl.text.trim(),
          amount: amount,
          date: _date,
          category: category,
          subcategory: subcategory,
          notes: notes,
        );
      } else {
        await notifier.add(
          merchantName: _merchantCtrl.text.trim(),
          amount: amount,
          date: _date,
          category: category,
          subcategory: subcategory,
          notes: notes,
          receiptImagePath: widget.initialData?['receiptImagePath'] as String?,
        );
      }

      if (mounted) context.pop();
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  /// Local theme override so the shared input fields and buttons adopt the
  /// 8px radius used everywhere on this screen, without affecting other screens.
  ThemeData _scopedTheme(BuildContext context) {
    final base = Theme.of(context);
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(_kRadius),
          borderSide: width == 0 ? BorderSide.none : BorderSide(color: color, width: width),
        );

    return base.copyWith(
      inputDecorationTheme: base.inputDecorationTheme.copyWith(
        border: border(Colors.transparent, 0),
        enabledBorder: border(Colors.transparent, 0),
        focusedBorder: border(AppColors.primary, 1.5),
        errorBorder: border(AppColors.error, 1.5),
        focusedErrorBorder: border(AppColors.error, 1.5),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: (base.elevatedButtonTheme.style ?? const ButtonStyle()).copyWith(
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(_kRadius)),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(categoryListProvider);
    final category = _resolveCategory(categories);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Expense' : 'Add Expense'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
        actions: [
          if (widget.initialData?['isFromScanner'] == true)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(_kRadius),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.document_scanner_rounded, size: 14, color: AppColors.primary),
                    SizedBox(width: 6),
                    Text(
                      'From Receipt',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
      body: category == null
          ? const Center(child: InlineLoader())
          : _buildForm(context, categories, category),
    );
  }

  Widget _buildForm(BuildContext context, List<CategoryModel> categories, CategoryModel category) {
    final subs = ref.watch(subcategoriesForCategoryProvider(category.id));
    final subcategory = _resolveSubcategory(subs);

    return Theme(
      data: _scopedTheme(context),
      child: GestureDetector(
        onTap: FocusScope.of(context).unfocus,
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
            children: [
              _PreviewCard(
                category: category,
                subcategory: subcategory,
                merchantCtrl: _merchantCtrl,
                amountCtrl: _amountCtrl,
              ),
              const SizedBox(height: 24),
              _SectionCard(
                children: [
                  AppTextField(
                    label: 'Merchant / Store',
                    hint: 'e.g. Starbucks, Amazon',
                    controller: _merchantCtrl,
                    prefixIcon: Icons.store_rounded,
                    textInputAction: TextInputAction.next,
                    validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 20),
                  AppTextField(
                    label: 'Amount',
                    hint: '0.00',
                    controller: _amountCtrl,
                    prefixIcon: Icons.attach_money_rounded,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}'))
                    ],
                    textInputAction: TextInputAction.next,
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'Required';
                      final n = double.tryParse(v);
                      if (n == null || n <= 0) return 'Enter a valid amount';
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),
                  _DateField(date: _date, onTap: _pickDate),
                ],
              ),
              const SizedBox(height: 16),
              _SectionCard(
                children: [
                  CategorySelector(
                    selectedId: category.id,
                    onChanged: (cat) => setState(() {
                      _categoryId = cat.id;
                      _subcategoryId = null; // subcategories differ per category
                    }),
                  ),
                  const SizedBox(height: 20),
                  SubcategorySelector(
                    categoryId: category.id,
                    selectedId: _subcategoryId,
                    onChanged: (sub) => setState(() => _subcategoryId = sub?.id),
                  ),
                  if (subcategory != null &&
                      subcategory.habitType != HabitType.neutral) ...[
                    const SizedBox(height: 14),
                    _HabitNote(habit: subcategory.habitType),
                  ],
                ],
              ),
              const SizedBox(height: 16),
              _SectionCard(
                children: [
                  AppTextField(
                    label: 'Notes (optional)',
                    hint: 'Add a note...',
                    controller: _notesCtrl,
                    prefixIcon: Icons.notes_rounded,
                    maxLines: 3,
                    textInputAction: TextInputAction.done,
                  ),
                ],
              ),
              const SizedBox(height: 32),
              AppButton(
                label: _isEditing ? 'Update Expense' : 'Save Expense',
                onPressed: () => _save(category, subcategory),
                isLoading: _isSaving,
                icon: Icons.check_rounded,
              ),
              if (_isEditing) ...[
                const SizedBox(height: 12),
                AppButton(
                  label: 'Delete Expense',
                  variant: AppButtonVariant.danger,
                  icon: Icons.delete_outline_rounded,
                  onPressed: _confirmDelete,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete() async {
    final router = GoRouter.of(context);
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(_kRadius)),
        title: const Text('Delete Expense'),
        content: const Text('Are you sure you want to delete this expense?'),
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
    if (confirm == true && mounted) {
      await ref.read(expenseProvider.notifier).delete(widget.expense!.id);
      if (mounted) router.pop();
    }
  }
}

/// A live summary at the top of the form that updates as the user types and
/// changes the category/subcategory — gives instant visual feedback.
class _PreviewCard extends StatelessWidget {
  final CategoryModel category;
  final SubcategoryModel? subcategory;
  final TextEditingController merchantCtrl;
  final TextEditingController amountCtrl;

  const _PreviewCard({
    required this.category,
    required this.subcategory,
    required this.merchantCtrl,
    required this.amountCtrl,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([merchantCtrl, amountCtrl]),
      builder: (context, _) {
        final amount = double.tryParse(amountCtrl.text.replaceAll(',', '')) ?? 0;
        final merchant = merchantCtrl.text.trim();
        final habit = subcategory?.habitType;

        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [category.color.withValues(alpha: 0.85), category.color],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(_kRadius),
            boxShadow: [
              BoxShadow(
                color: category.color.withValues(alpha: 0.35),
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
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(_kRadius),
                    ),
                    child: Icon(subcategory?.icon ?? category.icon, color: Colors.white, size: 26),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          subcategory != null
                              ? '${category.name} · ${subcategory!.name}'
                              : category.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          merchant.isEmpty ? 'New expense' : merchant,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.85),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (habit != null && habit != HabitType.neutral)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(_kRadius),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(habit.icon, color: Colors.white, size: 13),
                          const SizedBox(width: 4),
                          Text(
                            habit.shortLabel,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                CurrencyFormatter.format(amount),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Explains why a habit is flagged, nudging better choices.
class _HabitNote extends StatelessWidget {
  final HabitType habit;

  const _HabitNote({required this.habit});

  String get _message {
    switch (habit) {
      case HabitType.good:
        return 'Nice — this is a healthy, productive spend.';
      case HabitType.bad:
        return 'This is tagged as a bad habit. Spending here adds to your "bad habit" report.';
      case HabitType.neutral:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: habit.lightColor,
        borderRadius: BorderRadius.circular(_kRadius),
      ),
      child: Row(
        children: [
          Icon(habit.icon, size: 16, color: habit.color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _message,
              style: AppTextStyles.bodySmall.copyWith(color: habit.color, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}

/// A white rounded container that groups related form fields.
class _SectionCard extends StatelessWidget {
  final List<Widget> children;

  const _SectionCard({required this.children});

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
        children: children,
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  final DateTime date;
  final VoidCallback onTap;

  const _DateField({required this.date, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Date', style: AppTextStyles.labelLarge),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(_kRadius),
            ),
            child: Row(
              children: [
                const Icon(Icons.calendar_today_rounded, color: AppColors.textSecondary, size: 20),
                const SizedBox(width: 12),
                Text(DateFormatter.format(date), style: AppTextStyles.bodyLarge),
                const Spacer(),
                const Icon(Icons.arrow_drop_down_rounded, color: AppColors.textSecondary),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
