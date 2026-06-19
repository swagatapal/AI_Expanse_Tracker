import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/services/sync_service.dart';
import 'auth_provider.dart';

// ── State ────────────────────────────────────────────────────────────────────

enum SyncStatus { idle, syncing, restoring, success, error }

class SyncState {
  final SyncStatus status;
  final String? message;
  final DateTime? lastSyncedAt;

  const SyncState({
    this.status = SyncStatus.idle,
    this.message,
    this.lastSyncedAt,
  });

  bool get isBusy => status == SyncStatus.syncing || status == SyncStatus.restoring;

  SyncState copyWith({
    SyncStatus? status,
    String? message,
    DateTime? lastSyncedAt,
  }) {
    return SyncState(
      status: status ?? this.status,
      message: message ?? this.message,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
    );
  }
}

// ── Notifier ─────────────────────────────────────────────────────────────────

class SyncNotifier extends StateNotifier<SyncState> {
  static const _kLastSynced = 'sync_last_synced_at';

  final Ref _ref;
  final SyncService _service;

  SyncNotifier(this._ref, this._service) : super(const SyncState()) {
    _loadLastSynced();
  }

  Future<void> _loadLastSynced() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kLastSynced);
    if (raw != null) {
      state = state.copyWith(lastSyncedAt: DateTime.tryParse(raw));
    }
  }

  Future<void> _saveLastSynced(DateTime dt) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLastSynced, dt.toIso8601String());
  }

  String _userId() {
    final user = _ref.read(authProvider).user;
    if (user == null) throw StateError('Not authenticated');
    return user.id;
  }

  // ── Push ──────────────────────────────────────────────────────────────────

  Future<void> syncToCloud() async {
    if (state.isBusy) return;
    state = state.copyWith(status: SyncStatus.syncing, message: null);
    try {
      final result = await _service.syncToCloud(_userId());
      final now = DateTime.now();
      await _saveLastSynced(now);
      state = SyncState(
        status: SyncStatus.success,
        message:
            'Synced ${result.expensesUploaded} expenses, ${result.categoriesUploaded} categories.',
        lastSyncedAt: now,
      );
    } on StateError {
      state = state.copyWith(
        status: SyncStatus.error,
        message: 'You must be logged in to sync data.',
      );
    } catch (e) {
      state = state.copyWith(
        status: SyncStatus.error,
        message: 'Sync error: $e',
      );
    }
  }

  // ── Pull ──────────────────────────────────────────────────────────────────

  Future<void> restoreFromCloud(void Function() onDataRestored) async {
    if (state.isBusy) return;
    state = state.copyWith(status: SyncStatus.restoring, message: null);
    try {
      final result = await _service.restoreFromCloud(_userId());
      state = SyncState(
        status: SyncStatus.success,
        message:
            'Restored ${result.expensesRestored} expenses, ${result.categoriesRestored} categories.',
        lastSyncedAt: state.lastSyncedAt,
      );
      onDataRestored();
    } on StateError {
      state = state.copyWith(
        status: SyncStatus.error,
        message: 'You must be logged in to restore data.',
      );
    } catch (e) {
      state = state.copyWith(
        status: SyncStatus.error,
        message: 'Restore failed. Check your connection and try again.',
      );
    }
  }

  void clearStatus() => state = state.copyWith(status: SyncStatus.idle, message: null);
}

// ── Provider ──────────────────────────────────────────────────────────────────

final syncProvider = StateNotifierProvider<SyncNotifier, SyncState>(
  (ref) => SyncNotifier(ref, SyncService()),
);
