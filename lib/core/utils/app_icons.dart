import 'package:flutter/material.dart';

/// A curated registry of icons referenced by a stable string key.
///
/// Categories and subcategories are user-created (dynamic) and persist only an
/// [iconKey] string in SQLite. We resolve that key back to a *const* [IconData]
/// here so Flutter's icon tree-shaking keeps working in release builds — we
/// never construct `IconData` from a raw codepoint at runtime.
class AppIcons {
  AppIcons._();

  static const String fallbackKey = 'category';

  /// key -> const IconData. Add new entries freely; keys are persisted, so do
  /// not rename or remove existing keys once shipped.
  static const Map<String, IconData> registry = {
    'category': Icons.category_rounded,
    'restaurant': Icons.restaurant_rounded,
    'fastfood': Icons.fastfood_rounded,
    'coffee': Icons.local_cafe_rounded,
    'groceries': Icons.local_grocery_store_rounded,
    'bar': Icons.local_bar_rounded,
    'smoking': Icons.smoking_rooms_rounded,
    'cake': Icons.cake_rounded,
    'shopping': Icons.shopping_bag_rounded,
    'clothing': Icons.checkroom_rounded,
    'gift': Icons.card_giftcard_rounded,
    'travel': Icons.flight_rounded,
    'car': Icons.directions_car_rounded,
    'train': Icons.train_rounded,
    'fuel': Icons.local_gas_station_rounded,
    'taxi': Icons.local_taxi_rounded,
    'utilities': Icons.bolt_rounded,
    'wifi': Icons.wifi_rounded,
    'phone': Icons.phone_android_rounded,
    'home': Icons.home_rounded,
    'water': Icons.water_drop_rounded,
    'entertainment': Icons.movie_rounded,
    'games': Icons.sports_esports_rounded,
    'music': Icons.music_note_rounded,
    'subscription': Icons.subscriptions_rounded,
    'health': Icons.medical_services_rounded,
    'fitness': Icons.fitness_center_rounded,
    'spa': Icons.spa_rounded,
    'education': Icons.school_rounded,
    'book': Icons.menu_book_rounded,
    'pets': Icons.pets_rounded,
    'savings': Icons.savings_rounded,
    'investment': Icons.trending_up_rounded,
    'work': Icons.work_rounded,
    'family': Icons.family_restroom_rounded,
    'others': Icons.more_horiz_rounded,
  };

  static IconData resolve(String? key) =>
      registry[key] ?? registry[fallbackKey]!;

  /// Ordered list of (key, icon) pairs for an icon picker UI.
  static List<MapEntry<String, IconData>> get all => registry.entries.toList();
}
