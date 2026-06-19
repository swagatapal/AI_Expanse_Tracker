import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../providers/auth_provider.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _phoneCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  final _phoneFocus = FocusNode();

  bool _obscurePass = true;
  bool _obscureConfirm = true;

  late final AnimationController _anim;
  late final Animation<double> _fadeIn;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 400));
    _fadeIn = CurvedAnimation(parent: _anim, curve: Curves.easeOut);
    _anim.forward();

    // Pre-fill phone if a previous session exists on this device
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final saved = ref.read(authProvider).savedPhone;
      if (saved != null && saved.isNotEmpty) {
        _phoneCtrl.text = saved;
      }
    });
  }

  @override
  void dispose() {
    _anim.dispose();
    _phoneCtrl.dispose();
    _passwordCtrl.dispose();
    _nameCtrl.dispose();
    _confirmCtrl.dispose();
    _phoneFocus.dispose();
    super.dispose();
  }

  // Restart animation on step change
  void _restartAnim() {
    _anim.reset();
    _anim.forward();
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);

    // Navigate to home once authenticated
    ref.listen<AuthState>(authProvider, (prev, next) {
      if (next.step == LoginStep.authenticated && mounted) {
        context.go('/home');
      }
      if (prev?.step != next.step) _restartAnim();
    });

    return Scaffold(
      backgroundColor: AppColors.background,
      body: GestureDetector(
        onTap: FocusScope.of(context).unfocus,
        child: Column(
          children: [
            _TopBanner(step: auth.step),
            Expanded(
              child: FadeTransition(
                opacity: _fadeIn,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 32, 24, 40),
                  child: _buildStepContent(auth),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepContent(AuthState auth) {
    switch (auth.step) {
      case LoginStep.checking:
        return const _LoadingContent(message: 'Checking session…');

      case LoginStep.phone:
        return _PhasePhone(
          controller: _phoneCtrl,
          focusNode: _phoneFocus,
          isLoading: auth.isLoading,
          error: auth.error,
          onSubmit: () => ref.read(authProvider.notifier).submitPhone(_phoneCtrl.text),
        );

      case LoginStep.autoLoggingIn:
        return const _LoadingContent(message: 'Signing you in…');

      case LoginStep.password:
        return _PhasePassword(
          phone: auth.user?.phone ?? _phoneCtrl.text,
          controller: _passwordCtrl,
          obscure: _obscurePass,
          onToggleObscure: () => setState(() => _obscurePass = !_obscurePass),
          isLoading: auth.isLoading,
          error: auth.error,
          onSubmit: () =>
              ref.read(authProvider.notifier).submitPassword(_passwordCtrl.text),
          onBack: () {
            _passwordCtrl.clear();
            ref.read(authProvider.notifier).backToPhone();
          },
        );

      case LoginStep.registration:
        return _PhaseRegister(
          phone: _phoneCtrl.text,
          nameCtrl: _nameCtrl,
          passwordCtrl: _passwordCtrl,
          confirmCtrl: _confirmCtrl,
          obscurePass: _obscurePass,
          obscureConfirm: _obscureConfirm,
          onTogglePass: () => setState(() => _obscurePass = !_obscurePass),
          onToggleConfirm: () => setState(() => _obscureConfirm = !_obscureConfirm),
          isLoading: auth.isLoading,
          error: auth.error,
          onSubmit: () {
            if (_passwordCtrl.text != _confirmCtrl.text) {
              ref.read(authProvider.notifier);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Passwords do not match.')),
              );
              return;
            }
            ref.read(authProvider.notifier).submitRegistration(
                  phone: _phoneCtrl.text,
                  password: _passwordCtrl.text,
                  name: _nameCtrl.text,
                );
          },
          onBack: () {
            _passwordCtrl.clear();
            _confirmCtrl.clear();
            _nameCtrl.clear();
            ref.read(authProvider.notifier).backToPhone();
          },
        );

      case LoginStep.authenticated:
        return const _LoadingContent(message: 'Welcome back!');
    }
  }
}

// ── Top decorative banner ─────────────────────────────────────────────────────

class _TopBanner extends StatelessWidget {
  final LoginStep step;

  const _TopBanner({required this.step});

  String get _title {
    switch (step) {
      case LoginStep.registration:
        return 'Create Account';
      case LoginStep.password:
        return 'Enter Password';
      default:
        return 'Welcome Back';
    }
  }

  String get _subtitle {
    switch (step) {
      case LoginStep.registration:
        return 'Set up your Monety account';
      case LoginStep.password:
        return 'New device detected — verify your identity';
      default:
        return 'Sign in to continue';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        24,
        MediaQuery.of(context).padding.top + 28,
        24,
        32,
      ),
      decoration: const BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Logo
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.account_balance_wallet_rounded, color: Colors.white, size: 26),
          ),
          const SizedBox(height: 20),
          Text(_title, style: AppTextStyles.displayMedium.copyWith(color: Colors.white)),
          const SizedBox(height: 4),
          Text(_subtitle,
              style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 13)),
        ],
      ),
    );
  }
}

// ── Phase: phone entry ────────────────────────────────────────────────────────

class _PhasePhone extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool isLoading;
  final String? error;
  final VoidCallback onSubmit;

  const _PhasePhone({
    required this.controller,
    required this.focusNode,
    required this.isLoading,
    this.error,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Phone Number', style: AppTextStyles.headlineLarge),
        const SizedBox(height: 8),
        Text(
          'Enter your phone number to continue.',
          style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 32),
        _InputCard(
          child: _PhoneField(controller: controller, focusNode: focusNode, onSubmit: onSubmit),
        ),
        if (error != null) ...[const SizedBox(height: 12), _ErrorBanner(message: error!)],
        const SizedBox(height: 28),
        _PrimaryButton(
          label: 'Continue',
          icon: Icons.arrow_forward_rounded,
          isLoading: isLoading,
          onTap: onSubmit,
        ),
        const SizedBox(height: 24),
        const _DeviceHint(),
      ],
    );
  }
}

// ── Phase: password ───────────────────────────────────────────────────────────

class _PhasePassword extends StatelessWidget {
  final String phone;
  final TextEditingController controller;
  final bool obscure;
  final VoidCallback onToggleObscure;
  final bool isLoading;
  final String? error;
  final VoidCallback onSubmit;
  final VoidCallback onBack;

  const _PhasePassword({
    required this.phone,
    required this.controller,
    required this.obscure,
    required this.onToggleObscure,
    required this.isLoading,
    this.error,
    required this.onSubmit,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Enter Password', style: AppTextStyles.headlineLarge),
        const SizedBox(height: 8),
        _PhoneChip(phone: phone, onClear: onBack),
        const SizedBox(height: 32),
        _InputCard(
          child: _PasswordField(
            controller: controller,
            obscure: obscure,
            onToggle: onToggleObscure,
            onSubmit: onSubmit,
            hint: 'Your password',
          ),
        ),
        if (error != null) ...[const SizedBox(height: 12), _ErrorBanner(message: error!)],
        const SizedBox(height: 28),
        _PrimaryButton(
          label: 'Sign In',
          icon: Icons.lock_open_rounded,
          isLoading: isLoading,
          onTap: onSubmit,
        ),
        const SizedBox(height: 16),
        Center(
          child: TextButton(
            onPressed: onBack,
            child: const Text('Use a different number'),
          ),
        ),
      ],
    );
  }
}

// ── Phase: registration ───────────────────────────────────────────────────────

class _PhaseRegister extends StatelessWidget {
  final String phone;
  final TextEditingController nameCtrl;
  final TextEditingController passwordCtrl;
  final TextEditingController confirmCtrl;
  final bool obscurePass;
  final bool obscureConfirm;
  final VoidCallback onTogglePass;
  final VoidCallback onToggleConfirm;
  final bool isLoading;
  final String? error;
  final VoidCallback onSubmit;
  final VoidCallback onBack;

  const _PhaseRegister({
    required this.phone,
    required this.nameCtrl,
    required this.passwordCtrl,
    required this.confirmCtrl,
    required this.obscurePass,
    required this.obscureConfirm,
    required this.onTogglePass,
    required this.onToggleConfirm,
    required this.isLoading,
    this.error,
    required this.onSubmit,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('New Account', style: AppTextStyles.headlineLarge),
        const SizedBox(height: 8),
        _PhoneChip(phone: phone, onClear: onBack),
        const SizedBox(height: 24),
        _InputCard(
          child: Column(
            children: [
              _LabeledField(
                label: 'Full Name',
                child: TextFormField(
                  controller: nameCtrl,
                  textInputAction: TextInputAction.next,
                  style: AppTextStyles.bodyLarge,
                  decoration: const InputDecoration(
                    hintText: 'Your name',
                    prefixIcon: Icon(Icons.person_outline_rounded, size: 20, color: AppColors.textSecondary),
                  ),
                ),
              ),
              const Divider(height: 1),
              _LabeledField(
                label: 'Password',
                child: _PasswordField(
                  controller: passwordCtrl,
                  obscure: obscurePass,
                  onToggle: onTogglePass,
                  hint: 'Create a password',
                ),
              ),
              const Divider(height: 1),
              _LabeledField(
                label: 'Confirm Password',
                child: _PasswordField(
                  controller: confirmCtrl,
                  obscure: obscureConfirm,
                  onToggle: onToggleConfirm,
                  onSubmit: onSubmit,
                  hint: 'Repeat password',
                ),
              ),
            ],
          ),
        ),
        if (error != null) ...[const SizedBox(height: 12), _ErrorBanner(message: error!)],
        const SizedBox(height: 28),
        _PrimaryButton(
          label: 'Create Account',
          icon: Icons.check_rounded,
          isLoading: isLoading,
          onTap: onSubmit,
        ),
        const SizedBox(height: 16),
        Center(
          child: TextButton(
            onPressed: onBack,
            child: const Text('Use a different number'),
          ),
        ),
      ],
    );
  }
}

// ── Shared sub-widgets ────────────────────────────────────────────────────────

class _LoadingContent extends StatelessWidget {
  final String message;

  const _LoadingContent({required this.message});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 260,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2.5),
          const SizedBox(height: 20),
          Text(message, style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}

class _InputCard extends StatelessWidget {
  final Widget child;

  const _InputCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(color: AppColors.shadow, blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: child,
    );
  }
}

class _PhoneField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final VoidCallback onSubmit;

  const _PhoneField({
    required this.controller,
    required this.focusNode,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      focusNode: focusNode,
      keyboardType: TextInputType.phone,
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d\+\-\s]'))],
      textInputAction: TextInputAction.done,
      onFieldSubmitted: (_) => onSubmit(),
      style: AppTextStyles.bodyLarge,
      decoration: const InputDecoration(
        hintText: '+1 234 567 8901',
        prefixIcon: Icon(Icons.phone_outlined, size: 20, color: AppColors.textSecondary),
      ),
    );
  }
}

class _PasswordField extends StatelessWidget {
  final TextEditingController controller;
  final bool obscure;
  final VoidCallback onToggle;
  final VoidCallback? onSubmit;
  final String hint;

  const _PasswordField({
    required this.controller,
    required this.obscure,
    required this.onToggle,
    this.onSubmit,
    required this.hint,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      obscureText: obscure,
      textInputAction: onSubmit != null ? TextInputAction.done : TextInputAction.next,
      onFieldSubmitted: onSubmit != null ? (_) => onSubmit!() : null,
      style: AppTextStyles.bodyLarge,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20, color: AppColors.textSecondary),
        suffixIcon: IconButton(
          icon: Icon(
            obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
            size: 20,
            color: AppColors.textSecondary,
          ),
          onPressed: onToggle,
        ),
      ),
    );
  }
}

class _LabeledField extends StatelessWidget {
  final String label;
  final Widget child;

  const _LabeledField({required this.label, required this.child});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
                letterSpacing: 0.5,
              )),
          const SizedBox(height: 6),
          child,
        ],
      ),
    );
  }
}

class _PhoneChip extends StatelessWidget {
  final String phone;
  final VoidCallback onClear;

  const _PhoneChip({required this.phone, required this.onClear});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.phone_outlined, size: 14, color: AppColors.primary),
              const SizedBox(width: 6),
              Text(phone,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  )),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: onClear,
                child: const Icon(Icons.close_rounded, size: 14, color: AppColors.primary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isLoading;
  final VoidCallback onTap;

  const _PrimaryButton({
    required this.label,
    required this.icon,
    required this.isLoading,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: isLoading ? null : onTap,
        child: isLoading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(label),
                  const SizedBox(width: 8),
                  Icon(icon, size: 18),
                ],
              ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;

  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: AppColors.error, size: 16),
          const SizedBox(width: 10),
          Expanded(
            child: Text(message, style: const TextStyle(color: AppColors.error, fontSize: 13)),
          ),
        ],
      ),
    );
  }
}

class _DeviceHint extends StatelessWidget {
  const _DeviceHint();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.devices_rounded, size: 16, color: AppColors.primary),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'On this device, you will only need your phone number to sign in after your first login.',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }
}
