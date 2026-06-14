import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../providers/ai_insights_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_header.dart';

class AIInsightsScreen extends ConsumerWidget {
  const AIInsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(aiInsightsProvider);
    final settings = ref.watch(settingsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                const SliverToBoxAdapter(child: SizedBox(height: 20)),
                if (!settings.hasApiKey)
                  SliverFillRemaining(child: _NoApiKeyView(onSetup: () => context.go('/settings')))
                else if (state.isLoading)
                  const SliverFillRemaining(child: _LoadingView())
                else if (state.error != null)
                  SliverFillRemaining(
                    child: _ErrorView(
                      message: state.error!,
                      onRetry: () => ref.read(aiInsightsProvider.notifier).generateInsights(),
                    ),
                  )
                else if (state.hasReport)
                  SliverToBoxAdapter(child: _ReportView(report: state.report!, ref: ref))
                else
                  SliverFillRemaining(
                    child: _EmptyView(
                      onGenerate: () => ref.read(aiInsightsProvider.notifier).generateInsights(),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return AppHeader(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'AI Insights',
                      style: AppTextStyles.displayMedium.copyWith(color: Colors.white),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Powered by Mistral AI',
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NoApiKeyView extends StatelessWidget {
  final VoidCallback onSetup;

  const _NoApiKeyView({required this.onSetup});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppColors.warning.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.key_rounded, size: 36, color: AppColors.warning),
          ),
          const SizedBox(height: 20),
          Text('API Key Required', style: AppTextStyles.headlineLarge, textAlign: TextAlign.center),
          const SizedBox(height: 10),
          Text(
            'Add your Mistral AI API key in Settings to unlock AI-powered spending insights.',
            style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 28),
          AppButton(label: 'Go to Settings', icon: Icons.settings_rounded, onPressed: onSetup),
        ],
      ),
    );
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(40),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(
            width: 56,
            height: 56,
            child: CircularProgressIndicator(strokeWidth: 3, color: AppColors.primary),
          ),
          const SizedBox(height: 24),
          Text('Analyzing your expenses...', style: AppTextStyles.headlineSmall, textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Text(
            'This may take a few seconds',
            style: AppTextStyles.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppColors.error.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.error_outline_rounded, size: 36, color: AppColors.error),
          ),
          const SizedBox(height: 20),
          Text('Something went wrong', style: AppTextStyles.headlineLarge, textAlign: TextAlign.center),
          const SizedBox(height: 10),
          Text(message, style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary), textAlign: TextAlign.center),
          const SizedBox(height: 28),
          AppButton(label: 'Try Again', icon: Icons.refresh_rounded, onPressed: onRetry),
        ],
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  final VoidCallback onGenerate;

  const _EmptyView({required this.onGenerate});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.3), blurRadius: 20, offset: const Offset(0, 8))],
            ),
            child: const Icon(Icons.auto_awesome_rounded, size: 44, color: Colors.white),
          ),
          const SizedBox(height: 28),
          Text('Smart Spending Insights', style: AppTextStyles.headlineLarge, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          Text(
            'Generate a personalized AI report with spending patterns, category breakdowns, and actionable recommendations.',
            style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          _FeatureRow(icon: Icons.pie_chart_rounded, label: 'Category-wise breakdown'),
          const SizedBox(height: 10),
          _FeatureRow(icon: Icons.trending_up_rounded, label: 'Spending trends & patterns'),
          const SizedBox(height: 10),
          _FeatureRow(icon: Icons.lightbulb_rounded, label: 'Actionable recommendations'),
          const SizedBox(height: 36),
          AppButton(
            label: 'Generate Insights',
            icon: Icons.auto_awesome_rounded,
            onPressed: onGenerate,
          ),
        ],
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  final IconData icon;
  final String label;

  const _FeatureRow({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: AppColors.primary),
        ),
        const SizedBox(width: 14),
        Text(label, style: AppTextStyles.bodyMedium),
      ],
    );
  }
}

class _ReportView extends StatelessWidget {
  final String report;
  final WidgetRef ref;

  const _ReportView({required this.report, required this.ref});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 10, offset: const Offset(0, 4))],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        gradient: AppColors.primaryGradient,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 18),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('AI Spending Report', style: AppTextStyles.headlineSmall),
                          Text('Generated by Mistral AI', style: AppTextStyles.caption),
                        ],
                      ),
                    ),
                  ],
                ),
                const Divider(height: 24),
                _MarkdownText(text: report),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: 'Regenerate',
                  variant: AppButtonVariant.outlined,
                  icon: Icons.refresh_rounded,
                  onPressed: () => ref.read(aiInsightsProvider.notifier).generateInsights(),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: AppButton(
                  label: 'Clear',
                  variant: AppButtonVariant.secondary,
                  icon: Icons.clear_rounded,
                  onPressed: () => ref.read(aiInsightsProvider.notifier).clear(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MarkdownText extends StatelessWidget {
  final String text;

  const _MarkdownText({required this.text});

  @override
  Widget build(BuildContext context) {
    final lines = text.split('\n');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: lines.map((line) {
        if (line.startsWith('## ')) {
          return Padding(
            padding: const EdgeInsets.only(top: 14, bottom: 6),
            child: Text(line.substring(3), style: AppTextStyles.headlineMedium),
          );
        }
        if (line.startsWith('# ')) {
          return Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 6),
            child: Text(line.substring(2), style: AppTextStyles.headlineLarge),
          );
        }
        if (line.startsWith('**') && line.endsWith('**')) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              line.substring(2, line.length - 2),
              style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w600),
            ),
          );
        }
        if (line.startsWith('- ') || line.startsWith('• ')) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 4, left: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('• ', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700)),
                Expanded(child: Text(line.substring(2), style: AppTextStyles.bodyMedium)),
              ],
            ),
          );
        }
        if (line.trim().isEmpty) {
          return const SizedBox(height: 6);
        }
        return Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(line, style: AppTextStyles.bodyMedium),
        );
      }).toList(),
    );
  }
}
