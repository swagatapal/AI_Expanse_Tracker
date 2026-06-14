import '../../core/utils/category_helper.dart';

class ExpenseModel {
  final String id;
  final String merchantName;
  final double amount;
  final DateTime date;
  final ExpenseCategory category;
  final String? notes;
  final String? receiptImagePath;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ExpenseModel({
    required this.id,
    required this.merchantName,
    required this.amount,
    required this.date,
    required this.category,
    this.notes,
    this.receiptImagePath,
    required this.createdAt,
    required this.updatedAt,
  });

  ExpenseModel copyWith({
    String? id,
    String? merchantName,
    double? amount,
    DateTime? date,
    ExpenseCategory? category,
    String? notes,
    String? receiptImagePath,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ExpenseModel(
      id: id ?? this.id,
      merchantName: merchantName ?? this.merchantName,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      category: category ?? this.category,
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
      'category': category.dbValue,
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
      category: ExpenseCategory.fromString(map['category'] as String),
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
