import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsState {
  final String mistralApiKey;
  final double monthlyBudget;
  final String userName;

  const SettingsState({
    this.mistralApiKey = '',
    this.monthlyBudget = 0.0,
    this.userName = '',
  });

  bool get hasApiKey => mistralApiKey.isNotEmpty;

  SettingsState copyWith({
    String? mistralApiKey,
    double? monthlyBudget,
    String? userName,
  }) {
    return SettingsState(
      mistralApiKey: mistralApiKey ?? this.mistralApiKey,
      monthlyBudget: monthlyBudget ?? this.monthlyBudget,
      userName: userName ?? this.userName,
    );
  }
}

class SettingsNotifier extends StateNotifier<SettingsState> {
  static const _keyApiKey = 'mistral_api_key';
  static const _keyBudget = 'monthly_budget';
  static const _keyUserName = 'user_name';

  SettingsNotifier() : super(const SettingsState()) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    state = SettingsState(
      mistralApiKey: prefs.getString(_keyApiKey) ?? '',
      monthlyBudget: prefs.getDouble(_keyBudget) ?? 0.0,
      userName: prefs.getString(_keyUserName) ?? '',
    );
  }

  Future<void> saveApiKey(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyApiKey, key.trim());
    state = state.copyWith(mistralApiKey: key.trim());
  }

  Future<void> saveBudget(double budget) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_keyBudget, budget);
    state = state.copyWith(monthlyBudget: budget);
  }

  Future<void> saveUserName(String name) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyUserName, name.trim());
    state = state.copyWith(userName: name.trim());
  }
}

final settingsProvider =
    StateNotifierProvider<SettingsNotifier, SettingsState>((ref) => SettingsNotifier());
