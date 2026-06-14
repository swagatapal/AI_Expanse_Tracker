import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/services/mistral_service.dart';
import 'expense_provider.dart';
import 'settings_provider.dart';

class AIInsightsState {
  final bool isLoading;
  final String? report;
  final String? error;

  const AIInsightsState({
    this.isLoading = false,
    this.report,
    this.error,
  });

  bool get hasReport => report != null && report!.isNotEmpty;

  AIInsightsState copyWith({
    bool? isLoading,
    String? report,
    String? error,
  }) {
    return AIInsightsState(
      isLoading: isLoading ?? this.isLoading,
      report: report ?? this.report,
      error: error ?? this.error,
    );
  }

  AIInsightsState withLoading() => AIInsightsState(isLoading: true);
  AIInsightsState withReport(String r) => AIInsightsState(report: r);
  AIInsightsState withError(String e) => AIInsightsState(error: e);
}

class AIInsightsNotifier extends StateNotifier<AIInsightsState> {
  final Ref _ref;

  AIInsightsNotifier(this._ref) : super(const AIInsightsState());

  Future<void> generateInsights() async {
    final settings = _ref.read(settingsProvider);
    if (!settings.hasApiKey) {
      state = const AIInsightsState(
        error: 'No API key configured. Please add your Mistral API key in Settings.',
      );
      return;
    }

    state = state.withLoading();

    try {
      final expenses = _ref.read(allExpensesProvider);
      final service = MistralService(settings.mistralApiKey);
      final report = await service.generateSpendingInsights(expenses);
      state = state.withReport(report);
    } on Exception catch (e) {
      final message = e.toString().contains('401')
          ? 'Invalid API key. Please check your Mistral API key in Settings.'
          : 'Failed to generate insights. Please check your connection and try again.';
      state = state.withError(message);
    }
  }

  void clear() => state = const AIInsightsState();
}

final aiInsightsProvider =
    StateNotifierProvider<AIInsightsNotifier, AIInsightsState>(
  (ref) => AIInsightsNotifier(ref),
);
