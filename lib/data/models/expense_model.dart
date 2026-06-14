import 'package:flutter/material.dart';
import '../../core/utils/app_icons.dart';
import '../../core/utils/habit_type.dart';

/// A single expense.
///
/// Category and subcategory metadata are *denormalized* onto the row (name,
/// color, icon, habit type) so that:
///   • list rendering needs no provider lookups (fewer rebuilds, no joins), and
///   • historical reports stay accurate even if the source category/subcategory
///     is later edited or deleted.
class ExpenseModel {
  final String id;
  final String merchantName;
  final double amount;
  final DateTime date;

  final String categoryId;
  final String categoryName;
  final int categoryColorValue;
  final String categoryIconKey;

  final String? subcategoryId;
  final String? subcategoryName;
  final HabitType habitType;

  final String? notes;
  final String? receiptImagePath;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ExpenseModel({
    required this.id,
    required this.merchantName,
    required this.amount,
    required this.date,
    required this.categoryId,
    required this.categoryName,
    required this.categoryColorValue,
    required this.categoryIconKey,
    this.subcategoryId,
    this.subcategoryName,
    this.habitType = HabitType.neutral,
    this.notes,
    this.receiptImagePath,
    required this.createdAt,
    required this.updatedAt,
  });

  Color get categoryColor => Color(categoryColorValue);
  Color get categoryLightColor => categoryColor.withValues(alpha: 0.15);
  IconData get categoryIcon => AppIcons.resolve(categoryIconKey);

  /// What to show as the expense's secondary label: the subcategory when set,
  /// otherwise the category.
  String get detailLabel =>
      (subcategoryName != null && subcategoryName!.isNotEmpty)
          ? subcategoryName!
          : categoryName;

  ExpenseModel copyWith({
    String? id,
    String? merchantName,
    double? amount,
    DateTime? date,
    String? categoryId,
    String? categoryName,
    int? categoryColorValue,
    String? categoryIconKey,
    String? subcategoryId,
    String? subcategoryName,
    HabitType? habitType,
    String? notes,
    String? receiptImagePath,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool clearSubcategory = false,
  }) {
    return ExpenseModel(
      id: id ?? this.id,
      merchantName: merchantName ?? this.merchantName,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      categoryColorValue: categoryColorValue ?? this.categoryColorValue,
      categoryIconKey: categoryIconKey ?? this.categoryIconKey,
      subcategoryId: clearSubcategory ? null : (subcategoryId ?? this.subcategoryId),
      subcategoryName: clearSubcategory ? null : (subcategoryName ?? this.subcategoryName),
      habitType: habitType ?? this.habitType,
      notes: notes ?? this.notes,
      receiptImagePath: receiptImagePath ?? this.receiptImagePath,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'merchant_name': merchantName,
      'amount': amount,
      'date': date.toIso8601String(),
      'category_id': categoryId,
      'category_name': categoryName,
      'category_color': categoryColorValue,
      'category_icon': categoryIconKey,
      'subcategory_id': subcategoryId,
      'subcategory_name': subcategoryName,
      'habit_type': habitType.dbValue,
      'notes': notes,
      'receipt_image_path': receiptImagePath,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory ExpenseModel.fromMap(Map<String, dynamic> map) {
    return ExpenseModel(
      id: map['id'] as String,
      merchantName: map['merchant_name'] as String,
      amount: (map['amount'] as num).toDouble(),
      date: DateTime.parse(map['date'] as String),
      categoryId: map['category_id'] as String? ?? '',
      categoryName: map['category_name'] as String? ?? 'Others',
      categoryColorValue: (map['category_color'] as num?)?.toInt() ?? 0xFF95A5A6,
      categoryIconKey: map['category_icon'] as String? ?? AppIcons.fallbackKey,
      subcategoryId: map['subcategory_id'] as String?,
      subcategoryName: map['subcategory_name'] as String?,
      habitType: HabitType.fromString(map['habit_type'] as String?),
      notes: map['notes'] as String?,
      receiptImagePath: map['receipt_image_path'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is ExpenseModel && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
