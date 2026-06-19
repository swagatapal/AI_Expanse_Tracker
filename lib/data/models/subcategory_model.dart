import 'package:flutter/material.dart';
import '../../core/utils/app_icons.dart';
import '../../core/utils/habit_type.dart';

/// A user-manageable subcategory that belongs to a [CategoryModel] and carries
/// the habit classification (e.g. "Smoking" under "Food" → bad habit).
@immutable
class SubcategoryModel {
  final String id;
  final String categoryId;
  final String name;
  final HabitType habitType;
  final String iconKey;
  final int sortOrder;
  final DateTime createdAt;
  final bool isUserCreated;

  const SubcategoryModel({
    required this.id,
    required this.categoryId,
    required this.name,
    required this.habitType,
    required this.iconKey,
    required this.sortOrder,
    required this.createdAt,
    this.isUserCreated = false,
  });

  IconData get icon => AppIcons.resolve(iconKey);

  SubcategoryModel copyWith({
    String? id,
    String? categoryId,
    String? name,
    HabitType? habitType,
    String? iconKey,
    int? sortOrder,
    DateTime? createdAt,
    bool? isUserCreated,
  }) {
    return SubcategoryModel(
      id: id ?? this.id,
      categoryId: categoryId ?? this.categoryId,
      name: name ?? this.name,
      habitType: habitType ?? this.habitType,
      iconKey: iconKey ?? this.iconKey,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
      isUserCreated: isUserCreated ?? this.isUserCreated,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'category_id': categoryId,
        'name': name,
        'habit_type': habitType.dbValue,
        'icon_key': iconKey,
        'sort_order': sortOrder,
        'created_at': createdAt.toIso8601String(),
        'is_user_created': isUserCreated ? 1 : 0,
      };

  factory SubcategoryModel.fromMap(Map<String, dynamic> map) => SubcategoryModel(
        id: map['id'] as String,
        categoryId: map['category_id'] as String,
        name: map['name'] as String,
        habitType: HabitType.fromString(map['habit_type'] as String?),
        iconKey: map['icon_key'] as String,
        sortOrder: (map['sort_order'] as num).toInt(),
        createdAt: DateTime.parse(map['created_at'] as String),
        isUserCreated: (map['is_user_created'] as int? ?? 0) == 1,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is SubcategoryModel && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
