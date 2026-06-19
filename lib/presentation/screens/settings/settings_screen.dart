import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/expense_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../../providers/sync_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_header.dart';
import '../../widgets/app_text_field.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late final TextEditingController _apiKeyCtrl;
  late final TextEditingController _budgetCtrl;
  late final TextEditingController _nameCtrl;
  bool _obscureKey = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final s = ref.read(settingsProvider);
    _apiKeyCtrl = TextEditingController(text: s.mistralApiKey);
    _budgetCtrl = TextEditingController(
      text: s.monthlyBudget > 0 ? s.monthlyBudget.toStringAsFixed(0) : '',
    );
    _nameCtrl = TextEditingController(text: s.userName);
  }

  @override
  void dispose() {
    _apiKeyCtrl.dispose();
    _budgetCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    try {
      final notifier = ref.read(settingsProvider.notifier);
      await Future.wait([
        notifier.saveApiKey(_apiKeyCtrl.text),
        notifier.saveBudget(double.tryParse(_budgetCtrl.text) ?? 0),
        notifier.saveUserName(_nameCtrl.text),
      ]);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Settings saved successfully')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        title: const Text('Sign out?'),
        content: const Text(
          'Your local expenses and categories will be removed from this device. '
          'Make sure you have synced to the cloud before signing out, '
          'or your data will be lost.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await ref.read(authProvider.notifier).logout();
      // Reload expense provider so the cleared DB is reflected in memory.
      if (mounted) ref.read(expenseProvider.notifier).load();
      if (mounted) context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final authState = ref.watch(authProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          _buildHeader(authState),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
              children: [
                _SectionHeader(title: 'Profile'),
                const SizedBox(height: 16),
                if (authState.user != null) ...[
                  _InfoTile(
                    icon: Icons.person_rounded,
                    label: 'Signed in as',
                    value: authState.user!.name.isNotEmpty
                        ? authState.user!.name
                        : authState.user!.phone,
                    sublabel: authState.user!.name.isNotEmpty
                        ? authState.user!.phone
                        : null,
                  ),
                  const SizedBox(height: 12),
                ],
                AppTextField(
                  label: 'Display Name',
                  hint: 'Enter your name',
                  controller: _nameCtrl,
                  prefixIcon: Icons.badge_rounded,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: 28),
                _SectionHeader(title: 'Categories & Habits'),
                const SizedBox(height: 16),
                _NavTile(
                  icon: Icons.category_rounded,
                  title: 'Manage Categories',
                  subtitle: 'Add categories, subcategories & habit tags',
                  onTap: () => context.push('/manage-categories'),
                ),
                const SizedBox(height: 28),
                _SectionHeader(title: 'Budget'),
                const SizedBox(height: 16),
                AppTextField(
                  label: 'Monthly Budget (optional)',
                  hint: 'e.g. 2000',
                  controller: _budgetCtrl,
                  prefixIcon: Icons.account_balance_wallet_rounded,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: false),
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: 28),
                _SectionHeader(title: 'Cloud Sync'),
                const SizedBox(height: 8),
                Text(
                  'Back up your data to the cloud and restore it on any device.',
                  style: AppTextStyles.bodySmall,
                ),
                const SizedBox(height: 16),
                _CloudSyncSection(
                  onDataRestored: () =>
                      ref.read(expenseProvider.notifier).load(),
                ),
                const SizedBox(height: 28),
                _SectionHeader(title: 'Mistral AI Integration'),
                const SizedBox(height: 8),
                Text(
                  'Required for AI receipt scanning and spending insights.',
                  style: AppTextStyles.bodySmall,
                ),
                const SizedBox(height: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Mistral API Key', style: AppTextStyles.labelLarge),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _apiKeyCtrl,
                      obscureText: _obscureKey,
                      style: AppTextStyles.bodyMedium,
                      decoration: InputDecoration(
                        hintText: 'sk-...',
                        prefixIcon: const Icon(Icons.key_rounded,
                            color: AppColors.textSecondary, size: 20),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscureKey
                                ? Icons.visibility_rounded
                                : Icons.visibility_off_rounded,
                            color: AppColors.textSecondary,
                            size: 20,
                          ),
                          onPressed: () =>
                              setState(() => _obscureKey = !_obscureKey),
                        ),
                      ),
                    ),
                  ],
                ),
                if (settings.hasApiKey) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.success.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.check_circle_rounded,
                            color: AppColors.success, size: 16),
                        SizedBox(width: 8),
                        Text(
                          'API key is configured',
                          style: TextStyle(
                              color: AppColors.success,
                              fontSize: 13,
                              fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                _ApiKeyHelper(),
                const SizedBox(height: 36),
                AppButton(
                  label: 'Save Settings',
                  icon: Icons.check_rounded,
                  onPressed: _save,
                  isLoading: _isSaving,
                ),
                const SizedBox(height: 16),
                _LogoutButton(onTap: _confirmLogout),
                const SizedBox(height: 40),
                _AboutSection(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(AuthState authState) {
    return AppHeader(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Settings',
                  style:
                      AppTextStyles.displayMedium.copyWith(color: Colors.white),
                ),
                const SizedBox(height: 2),
                Text(
                  authState.user != null
                      ? 'Hello, ${authState.user!.name.isNotEmpty ? authState.user!.name : authState.user!.phone}'
                      : 'Manage your profile & preferences',
                  style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8), fontSize: 12),
                ),
              ],
            ),
          ),
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(8),
            ),
            child:
                const Icon(Icons.settings_rounded, color: Colors.white, size: 20),
          ),
        ],
      ),
    );
  }
}

// ── Cloud Sync Section ────────────────────────────────────────────────────────

class _CloudSyncSection extends ConsumerWidget {
  final VoidCallback onDataRestored;

  const _CloudSyncSection({required this.onDataRestored});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sync = ref.watch(syncProvider);
    final isBusy = sync.isBusy;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          // Last synced row
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.cloud_rounded,
                      color: AppColors.primary, size: 18),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Last synced', style: AppTextStyles.labelLarge),
                      const SizedBox(height: 2),
                      Text(
                        sync.lastSyncedAt != null
                            ? DateFormat('dd MMM yyyy, hh:mm a')
                                .format(sync.lastSyncedAt!)
                            : 'Never synced',
                        style: AppTextStyles.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Status message
          if (sync.message != null) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: sync.status == SyncStatus.error
                      ? AppColors.error.withValues(alpha: 0.08)
                      : AppColors.success.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(
                      sync.status == SyncStatus.error
                          ? Icons.error_outline_rounded
                          : Icons.check_circle_outline_rounded,
                      size: 15,
                      color: sync.status == SyncStatus.error
                          ? AppColors.error
                          : AppColors.success,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        sync.message!,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: sync.status == SyncStatus.error
                              ? AppColors.error
                              : AppColors.success,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],

          const Divider(height: 1),

          // Sync to Cloud button
          _SyncActionTile(
            icon: Icons.cloud_upload_rounded,
            title: 'Sync to Cloud',
            subtitle: 'Upload all local data to your account',
            isLoading: sync.status == SyncStatus.syncing,
            disabled: isBusy,
            onTap: () => ref.read(syncProvider.notifier).syncToCloud(),
          ),

          const Divider(height: 1, indent: 14, endIndent: 14),

          // Restore from Cloud button
          _SyncActionTile(
            icon: Icons.cloud_download_rounded,
            title: 'Restore from Cloud',
            subtitle: 'Download your cloud data to this device',
            isLoading: sync.status == SyncStatus.restoring,
            disabled: isBusy,
            onTap: () => ref
                .read(syncProvider.notifier)
                .restoreFromCloud(onDataRestored),
          ),
        ],
      ),
    );
  }
}

class _SyncActionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool isLoading;
  final bool disabled;
  final VoidCallback onTap;

  const _SyncActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isLoading,
    required this.disabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: disabled ? null : onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: isLoading
                    ? const Padding(
                        padding: EdgeInsets.all(9),
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: AppColors.primary),
                      )
                    : Icon(icon, color: AppColors.primary, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: AppTextStyles.labelLarge.copyWith(
                          color: disabled && !isLoading
                              ? AppColors.textLight
                              : null,
                        )),
                    const SizedBox(height: 2),
                    Text(subtitle, style: AppTextStyles.bodySmall),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: disabled ? AppColors.textLight : AppColors.textLight,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Logout Button ─────────────────────────────────────────────────────────────

class _LogoutButton extends StatelessWidget {
  final VoidCallback onTap;

  const _LogoutButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.error.withValues(alpha: 0.07),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.logout_rounded, color: AppColors.error, size: 18),
              const SizedBox(width: 8),
              Text(
                'Sign Out',
                style: AppTextStyles.labelLarge
                    .copyWith(color: AppColors.error),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Info Tile ─────────────────────────────────────────────────────────────────

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String? sublabel;

  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
    this.sublabel,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
            color: AppColors.primary.withValues(alpha: 0.15), width: 1),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: AppColors.primary, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppTextStyles.caption),
                const SizedBox(height: 2),
                Text(value,
                    style: AppTextStyles.labelLarge
                        .copyWith(color: AppColors.textPrimary)),
                if (sublabel != null) ...[
                  const SizedBox(height: 1),
                  Text(sublabel!, style: AppTextStyles.caption),
                ],
              ],
            ),
          ),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.success.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Text(
              'Active',
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.success),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Nav Tile ──────────────────────────────────────────────────────────────────

class _NavTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _NavTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: AppColors.primary, size: 20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppTextStyles.labelLarge),
                    const SizedBox(height: 2),
                    Text(subtitle, style: AppTextStyles.bodySmall),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded,
                  color: AppColors.textLight),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Section Header ────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
            width: 4,
            height: 18,
            decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(2))),
        const SizedBox(width: 10),
        Text(title, style: AppTextStyles.headlineMedium),
      ],
    );
  }
}

// ── API Key Helper ────────────────────────────────────────────────────────────

class _ApiKeyHelper extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.info_outline_rounded, size: 16, color: AppColors.primary),
              SizedBox(width: 6),
              Text(
                'How to get your API key',
                style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                    fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '1. Visit console.mistral.ai\n2. Create an account or sign in\n3. Navigate to API Keys section\n4. Create a new key and paste it here',
            style: AppTextStyles.bodySmall.copyWith(height: 1.6),
          ),
        ],
      ),
    );
  }
}

// ── About Section ─────────────────────────────────────────────────────────────

class _AboutSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(),
        const SizedBox(height: 16),
        Center(
          child: Column(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                    gradient: AppColors.primaryGradient,
                    borderRadius: BorderRadius.circular(14)),
                child: const Icon(Icons.account_balance_wallet_rounded,
                    color: Colors.white, size: 24),
              ),
              const SizedBox(height: 12),
              Text('Monety',
                  style: AppTextStyles.headlineLarge
                      .copyWith(color: AppColors.primary)),
              const SizedBox(height: 4),
              Text('Version 1.0.0', style: AppTextStyles.caption),
              const SizedBox(height: 4),
              Text('Expense Tracker with AI Insights',
                  style: AppTextStyles.bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}
