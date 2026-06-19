import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/services/auth_service.dart';
import '../data/models/user_model.dart';

// ── State ────────────────────────────────────────────────────────────────────

enum LoginStep {
  /// App booting: checking local session.
  checking,

  /// No active session — collecting phone number.
  phone,

  /// Phone found + device already registered → auto-login in progress.
  autoLoggingIn,

  /// Phone found + device unknown → waiting for password.
  password,

  /// Phone not found on server → registering new account.
  registration,

  /// Successfully authenticated.
  authenticated,
}

class AuthState {
  final LoginStep step;
  final AppUser? user;
  final bool isLoading;
  final String? error;

  /// Phone pre-filled from a previous session on this device (for UX).
  final String? savedPhone;

  const AuthState({
    this.step = LoginStep.checking,
    this.user,
    this.isLoading = false,
    this.error,
    this.savedPhone,
  });

  bool get isAuthenticated => step == LoginStep.authenticated && user != null;

  AuthState copyWith({
    LoginStep? step,
    AppUser? user,
    bool? isLoading,
    String? error,
    String? savedPhone,
    bool clearError = false,
    bool clearUser = false,
  }) {
    return AuthState(
      step: step ?? this.step,
      user: clearUser ? null : (user ?? this.user),
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
      savedPhone: savedPhone ?? this.savedPhone,
    );
  }
}

// ── Notifier ─────────────────────────────────────────────────────────────────

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthService _auth;

  AuthNotifier(this._auth) : super(const AuthState()) {
    initialize();
  }

  // ── Boot-time session check ───────────────────────────────────────────────

  Future<void> initialize() async {
    try {
      final session = await _auth.readSession();
      if (session != null) {
        // We have an active session — verify device still matches
        final result = await _auth.checkPhone(session.phone);
        if (result.user != null && result.deviceKnown == true) {
          state = AuthState(
            step: LoginStep.authenticated,
            user: result.user,
          );
          return;
        }
      }
      // No valid session or device mismatch — show login
      final savedPhone = await _auth.getSavedPhone();
      state = AuthState(step: LoginStep.phone, savedPhone: savedPhone);
    } catch (_) {
      final savedPhone = await _auth.getSavedPhone();
      state = AuthState(step: LoginStep.phone, savedPhone: savedPhone);
    }
  }

  // ── Phase 1: phone submitted ──────────────────────────────────────────────

  /// Returns `true` when the caller should go to home (auto-login happened).
  Future<void> submitPhone(String phone) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final result = await _auth.checkPhone(phone.trim());

      if (result.user == null) {
        // New user — go to registration
        state = state.copyWith(step: LoginStep.registration, isLoading: false);
        return;
      }

      if (result.deviceKnown == true) {
        // Known device → auto-login
        state = state.copyWith(step: LoginStep.autoLoggingIn, isLoading: false);
        final user = await _auth.loginWithDevice(result.user!);
        state = AuthState(step: LoginStep.authenticated, user: user);
      } else {
        // Unknown device → ask for password
        state = state.copyWith(
          step: LoginStep.password,
          user: result.user,
          isLoading: false,
        );
      }
    } on AuthException catch (e) {
      state = state.copyWith(isLoading: false, error: e.message);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Error: $e',
      );
    }
  }

  // ── Phase 2a: password submitted ─────────────────────────────────────────

  Future<void> submitPassword(String password) async {
    final existingUser = state.user;
    if (existingUser == null) return;

    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final user = await _auth.loginWithPassword(existingUser, password);
      state = AuthState(step: LoginStep.authenticated, user: user);
    } on AuthException catch (e) {
      state = state.copyWith(isLoading: false, error: e.message);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Error: $e',
      );
    }
  }

  // ── Phase 2b: registration submitted ─────────────────────────────────────

  Future<void> submitRegistration({
    required String phone,
    required String password,
    required String name,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final user = await _auth.register(phone.trim(), password, name.trim());
      state = AuthState(step: LoginStep.authenticated, user: user);
    } on AuthException catch (e) {
      state = state.copyWith(isLoading: false, error: e.message);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Error: $e',
      );
    }
  }

  // ── Logout ────────────────────────────────────────────────────────────────

  Future<void> logout() async {
    await _auth.logout();
    final savedPhone = await _auth.getSavedPhone();
    state = AuthState(step: LoginStep.phone, savedPhone: savedPhone);
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  void clearError() => state = state.copyWith(clearError: true);

  void backToPhone() {
    state = state.copyWith(
      step: LoginStep.phone,
      clearUser: true,
      clearError: true,
      isLoading: false,
    );
  }
}

// ── Provider ──────────────────────────────────────────────────────────────────

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>(
  (ref) => AuthNotifier(AuthService()),
);
