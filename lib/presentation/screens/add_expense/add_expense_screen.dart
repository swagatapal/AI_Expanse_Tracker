import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/utils/category_helper.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../data/models/expense_model.dart';
import '../../../providers/expense_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/category_selector.dart';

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

  late ExpenseCategory _category;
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
    _category = e?.category ??
        (init?['category'] != null
            ? ExpenseCategory.fromString(init!['category'] as String)
            : ExpenseCategory.food);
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

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    try {
      final amount = double.tryParse(_amountCtrl.text.replaceAll(',', '')) ?? 0;
      final notifier = ref.read(expenseProvider.notifier);

      if (_isEditing) {
        await notifier.update(
          widget.expense!.copyWith(
            merchantName: _merchantCtrl.text.trim(),
            amount: amount,
            date: _date,
            category: _category,
            notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
          ),
        );
      } else {
        await notifier.add(
          merchantName: _merchantCtrl.text.trim(),
          amount: amount,
          date: _date,
          category: _category,
          notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
          receiptImagePath: widget.initialData?['receiptImagePath'] as String?,
        );
      }

      if (mounted) context.pop();
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        title: Text(_isEditing ? 'Edit Expense' : 'Add Expense', ),
        leading: IconButton(
          icon:  Icon(Icons.arrow_back_ios_new_rounded,),
          onPressed: () => context.pop(),
        ),
        actions: [
          if (widget.initialData?['isFromScanner'] == true)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Chip(
                label: const Text('From Receipt', style: TextStyle(fontSize: 11)),
                avatar: const Icon(Icons.document_scanner_rounded, size: 14, color: AppColors.primary),
                backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                padding: EdgeInsets.zero,
              ),
            ),
        ],
      ),
      body: GestureDetector(
        onTap: FocusScope.of(context).unfocus,
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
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
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}'))],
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
              const SizedBox(height: 24),
              CategorySelector(
                selected: _category,
                onChanged: (cat) => setState(() => _category = cat),
              ),
              const SizedBox(height: 20),
              AppTextField(
                label: 'Notes (optional)',
                hint: 'Add a note...',
                controller: _notesCtrl,
                prefixIcon: Icons.notes_rounded,
                maxLines: 3,
                textInputAction: TextInputAction.done,
              ),
              const SizedBox(height: 36),
              AppButton(
                label: _isEditing ? 'Update Expense' : 'Save Expense',
                onPressed: _save,
                isLoading: _isSaving,
                icon: Icons.check_rounded,
              ),
              if (_isEditing) ...[
                const SizedBox(height: 12),
                AppButton(
                  label: 'Delete Expense',
                  variant: AppButtonVariant.danger,
                  icon: Icons.delete_outline_rounded,
                  onPressed: () async {
                    final router = GoRouter.of(context);
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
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
                  },
                ),
              ],
            ],
          ),
        ),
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
              borderRadius: BorderRadius.circular(14),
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
