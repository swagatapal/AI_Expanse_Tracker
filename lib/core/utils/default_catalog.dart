import 'habit_type.dart';

/// Seed definition for a default category.
class SeedCategory {
  final String id;
  final String name;
  final int colorValue;
  final String iconKey;
  final List<SeedSubcategory> subcategories;

  const SeedCategory({
    required this.id,
    required this.name,
    required this.colorValue,
    required this.iconKey,
    this.subcategories = const [],
  });
}

class SeedSubcategory {
  final String id;
  final String name;
  final HabitType habit;
  final String iconKey;

  const SeedSubcategory({
    required this.id,
    required this.name,
    required this.habit,
    required this.iconKey,
  });
}

/// The starter set of categories and subcategories inserted on first launch (or
/// when migrating an existing v1 database). Ids are stable string slugs so v1
/// expenses can be mapped by their old category name during migration.
class DefaultCatalog {
  DefaultCatalog._();

  static const List<SeedCategory> categories = [
    SeedCategory(
      id: 'cat_food',
      name: 'Food',
      colorValue: 0xFFFF6B6B,
      iconKey: 'restaurant',
      subcategories: [
        SeedSubcategory(id: 'sub_groceries', name: 'Groceries', habit: HabitType.good, iconKey: 'groceries'),
        SeedSubcategory(id: 'sub_restaurant', name: 'Restaurant', habit: HabitType.neutral, iconKey: 'restaurant'),
        SeedSubcategory(id: 'sub_fastfood', name: 'Fast Food', habit: HabitType.bad, iconKey: 'fastfood'),
        SeedSubcategory(id: 'sub_smoking', name: 'Smoking', habit: HabitType.bad, iconKey: 'smoking'),
        SeedSubcategory(id: 'sub_alcohol', name: 'Alcohol', habit: HabitType.bad, iconKey: 'bar'),
      ],
    ),
    SeedCategory(
      id: 'cat_shopping',
      name: 'Shopping',
      colorValue: 0xFFFFAD47,
      iconKey: 'shopping',
      subcategories: [
        SeedSubcategory(id: 'sub_essentials', name: 'Essentials', habit: HabitType.good, iconKey: 'groceries'),
        SeedSubcategory(id: 'sub_clothing', name: 'Clothing', habit: HabitType.neutral, iconKey: 'clothing'),
        SeedSubcategory(id: 'sub_gadgets', name: 'Gadgets', habit: HabitType.neutral, iconKey: 'phone'),
      ],
    ),
    SeedCategory(
      id: 'cat_travel',
      name: 'Travel',
      colorValue: 0xFF47ADFF,
      iconKey: 'travel',
      subcategories: [
        SeedSubcategory(id: 'sub_commute', name: 'Commute', habit: HabitType.neutral, iconKey: 'car'),
        SeedSubcategory(id: 'sub_fuel', name: 'Fuel', habit: HabitType.neutral, iconKey: 'fuel'),
        SeedSubcategory(id: 'sub_vacation', name: 'Vacation', habit: HabitType.neutral, iconKey: 'travel'),
      ],
    ),
    SeedCategory(
      id: 'cat_utilities',
      name: 'Utilities',
      colorValue: 0xFF9B59B6,
      iconKey: 'utilities',
      subcategories: [
        SeedSubcategory(id: 'sub_electricity', name: 'Electricity', habit: HabitType.good, iconKey: 'utilities'),
        SeedSubcategory(id: 'sub_internet', name: 'Internet', habit: HabitType.good, iconKey: 'wifi'),
        SeedSubcategory(id: 'sub_phonebill', name: 'Phone Bill', habit: HabitType.neutral, iconKey: 'phone'),
      ],
    ),
    SeedCategory(
      id: 'cat_entertainment',
      name: 'Entertainment',
      colorValue: 0xFF2ECC71,
      iconKey: 'entertainment',
      subcategories: [
        SeedSubcategory(id: 'sub_movies', name: 'Movies', habit: HabitType.neutral, iconKey: 'entertainment'),
        SeedSubcategory(id: 'sub_gaming', name: 'Gaming', habit: HabitType.neutral, iconKey: 'games'),
        SeedSubcategory(id: 'sub_subscriptions', name: 'Subscriptions', habit: HabitType.neutral, iconKey: 'subscription'),
      ],
    ),
    SeedCategory(
      id: 'cat_others',
      name: 'Others',
      colorValue: 0xFF95A5A6,
      iconKey: 'others',
      subcategories: [
        SeedSubcategory(id: 'sub_health', name: 'Health', habit: HabitType.good, iconKey: 'health'),
        SeedSubcategory(id: 'sub_education', name: 'Education', habit: HabitType.good, iconKey: 'education'),
        SeedSubcategory(id: 'sub_savings', name: 'Savings', habit: HabitType.good, iconKey: 'savings'),
        SeedSubcategory(id: 'sub_misc', name: 'Miscellaneous', habit: HabitType.neutral, iconKey: 'others'),
      ],
    ),
  ];

  /// Fallback category used when a v1 expense's category name matches nothing.
  static const String fallbackCategoryId = 'cat_others';
}
