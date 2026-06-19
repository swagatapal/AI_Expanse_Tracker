import 'package:flutter/material.dart';
import '../../core/utils/app_icons.dart';

/// A user-manageable, top-level spending category stored in SQLite.
@immutable
class CategoryModel {
  final String id;
  final String name;
  final int colorValue;
  final String iconKey;
  final int sortOrder;
  final DateTime createdAt;
  final bool isUserCreated;

  const CategoryModel({
    required this.id,
    required this.name,
    required this.colorValue,
    required this.iconKey,
    required this.sortOrder,
    required this.createdAt,
    this.isUserCreated = false,
  });

  Color get color => Color(colorValue);
  Color get lightColor => color.withValues(alpha: 0.15);
  IconData get icon => AppIcons.resolve(iconKey);

  CategoryModel copyWith({
    String? id,
    String? name,
    int? colorValue,
    String? iconKey,
    int? sortOrder,
    DateTime? createdAt,
    bool? isUserCreated,
  }) {
    return CategoryModel(
      id: id ?? this.id,
      name: name ?? this.name,
      colorValue: colorValue ?? this.colorValue,
      iconKey: iconKey ?? this.iconKey,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
      isUserCreated: isUserCreated ?? this.isUserCreated,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'color_value': colorValue,
        'icon_key': iconKey,
        'sort_order': sortOrder,
        'created_at': createdAt.toIso8601String(),
        'is_user_created': isUserCreated ? 1 : 0,
      };

  factory CategoryModel.fromMap(Map<String, dynamic> map) => CategoryModel(
        id: map['id'] as String,
        name: map['name'] as String,
        colorValue: (map['color_value'] as num).toInt(),
        iconKey: map['icon_key'] as String,
        sortOrder: (map['sort_order'] as num).toInt(),
        createdAt: DateTime.parse(map['created_at'] as String),
        isUserCreated: (map['is_user_created'] as int? ?? 0) == 1,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is CategoryModel && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
