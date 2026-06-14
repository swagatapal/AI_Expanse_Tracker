import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

enum ExpenseCategory {
  food,
  shopping,
  travel,
  utilities,
  entertainment,
  others;

  String get displayName {
    switch (this) {
      case food:
        return 'Food';
      case shopping:
        return 'Shopping';
      case travel:
        return 'Travel';
      case utilities:
        return 'Utilities';
      case entertainment:
        return 'Entertainment';
      case others:
        return 'Others';
    }
  }

  String get dbValue => displayName;

  static ExpenseCategory fromString(String value) {
    return ExpenseCategory.values.firstWhere(
      (e) => e.displayName.toLowerCase() == value.toLowerCase(),
      orElse: () => ExpenseCategory.others,
    );
  }

  Color get color {
    switch (this) {
      case food:
        return AppColors.catFood;
      case shopping:
        return AppColors.catShopping;
      case travel:
        return AppColors.catTravel;
      case utilities:
        return AppColors.catUtilities;
      case entertainment:
        return AppColors.catEntertainment;
      case others:
        return AppColors.catOthers;
    }
  }

  Color get lightColor => color.withValues(alpha: 0.15);

  IconData get icon {
    switch (this) {
      case food:
        return Icons.restaurant_rounded;
      case shopping:
        return Icons.shopping_bag_rounded;
      case travel:
        return Icons.flight_rounded;
      case utilities:
        return Icons.bolt_rounded;
      case entertainment:
        return Icons.movie_rounded;
      case others:
        return Icons.more_horiz_rounded;
    }
  }
}
