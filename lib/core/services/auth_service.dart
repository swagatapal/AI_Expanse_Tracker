import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../../core/database/app_database.dart';
import '../../data/models/user_model.dart';

// ---------------------------------------------------------------------------
// Exceptions
// ---------------------------------------------------------------------------

class AuthException implements Exception {
  final String message;
  const AuthException(this.message);
  @override
  String toString() => message;
}

class PhoneNotFoundException extends AuthException {
  const PhoneNotFoundException() : super('No account found with this phone number.');
}

class WrongPasswordException extends AuthException {
  const WrongPasswordException() : super('Incorrect password. Please try again.');
}

class PhoneAlreadyExistsException extends AuthException {
  const PhoneAlreadyExistsException() : super('An account already exists with this phone number.');
}

// ---------------------------------------------------------------------------
// Constants (SharedPreferences keys)
// ---------------------------------------------------------------------------

const _kUserId = 'auth_user_id';
const _kPhone = 'auth_phone';
const _kName = 'auth_name';
const _kDeviceId = 'auth_device_id';
const _kIsActive = 'auth_is_active';
const _kLastUserId = 'auth_last_user_id';

// ---------------------------------------------------------------------------
// AuthService
// ---------------------------------------------------------------------------

class AuthService {
  static final AuthService _instance = AuthService._();
  factory AuthService() => _instance;
  AuthService._();

  SupabaseClient get _db => Supabase.instance.client;

  // ── Password hashing ────────────────────────────────────────────────────

  static const _pepper = 'Monety_v1_3xp3ns3_p3pp3r';

  String hashPassword(String password) {
    final key = utf8.encode(_pepper);
    final msg = utf8.encode(password);
    return Hmac(sha256, key).convert(msg).toString();
  }

  // ── Device ID ────────────────────────────────────────────────────────────

  Future<String> getDeviceId() async {
    final prefs = await SharedPreferences.getInstance();
    final cached = prefs.getString(_kDeviceId);
    if (cached != null && cached.isNotEmpty) return cached;

    final id = await _resolveDeviceId();
    await prefs.setString(_kDeviceId, id);
    return id;
  }

  Future<String> _resolveDeviceId() async {
    try {
      final plugin = DeviceInfoPlugin();
      if (Platform.isAndroid) {
        return (await plugin.androidInfo).id;
      } else if (Platform.isIOS) {
        return (await plugin.iosInfo).identifierForVendor ?? 'ios_unknown';
      }
    } catch (_) {}
    return const Uuid().v4(); // fallback unique ID
  }

  // ── Local session ─────────────────────────────────────────────────────────

  Future<LocalSession?> readSession() async {
    final prefs = await SharedPreferences.getInstance();
    final active = prefs.getBool(_kIsActive) ?? false;
    if (!active) return null;

    final userId = prefs.getString(_kUserId);
    final phone = prefs.getString(_kPhone);
    final name = prefs.getString(_kName);
    final deviceId = prefs.getString(_kDeviceId);

    if (userId == null || phone == null || deviceId == null) return null;
    return LocalSession(userId: userId, phone: phone, name: name ?? '', deviceId: deviceId);
  }

  Future<void> _saveSession(AppUser user, String deviceId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kUserId, user.id);
    await prefs.setString(_kPhone, user.phone);
    await prefs.setString(_kName, user.name);
    await prefs.setString(_kDeviceId, deviceId);
    await prefs.setString(_kLastUserId, user.id);
    await prefs.setBool(_kIsActive, true);
  }

  /// If a different user is logging in on this device, wipe all local data so
  /// the previous user's expenses and categories are not visible.
  Future<void> _clearIfUserChanged(String incomingUserId) async {
    final prefs = await SharedPreferences.getInstance();
    final lastId = prefs.getString(_kLastUserId);
    if (lastId != null && lastId != incomingUserId) {
      await AppDatabase.instance.clearUserData();
    }
  }

  /// Clears active flag AND local data, keeps phone/deviceId for re-login UX.
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kIsActive, false);
    await prefs.remove(_kUserId);
    await prefs.remove(_kName);
    // Wipe all user-generated local data so the next person who logs in on
    // this device starts with a clean slate.
    await AppDatabase.instance.clearUserData();
    // Keep _kPhone, _kDeviceId, _kLastUserId for quick re-login on same device.
  }

  /// Returns the phone stored from the last login on this device (if any).
  Future<String?> getSavedPhone() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kPhone);
  }

  // ── Supabase queries ──────────────────────────────────────────────────────

  Future<Map<String, dynamic>?> _fetchUserByPhone(String phone) async {
    return await _db.from('app_users').select().eq('phone', phone).maybeSingle();
  }

  Future<bool> _isDeviceRegistered(String userId, String deviceId) async {
    final result = await _db
        .from('app_user_devices')
        .select('id')
        .eq('user_id', userId)
        .eq('device_id', deviceId)
        .maybeSingle();
    return result != null;
  }

  Future<void> _registerDevice(String userId, String deviceId) async {
    await _db.from('app_user_devices').upsert(
      {'user_id': userId, 'device_id': deviceId, 'last_login': DateTime.now().toUtc().toIso8601String()},
      onConflict: 'user_id,device_id',
    );
  }

  // ── Public auth methods ───────────────────────────────────────────────────

  /// Phase 1: given a phone number decide what the caller should show next.
  ///   Returns `null`  → phone not found (new user, show registration).
  ///   Returns `true`  → phone found + device already registered → auto-login.
  ///   Returns `false` → phone found + device unknown → need password.
  Future<({bool? deviceKnown, AppUser? user})> checkPhone(String phone) async {
    final row = await _fetchUserByPhone(phone);
    if (row == null) return (deviceKnown: null, user: null);

    final user = AppUser.fromMap(row);
    final deviceId = await getDeviceId();
    final known = await _isDeviceRegistered(user.id, deviceId);
    return (deviceKnown: known, user: user);
  }

  /// Auto-login when device is already registered (no password needed).
  Future<AppUser> loginWithDevice(AppUser user) async {
    await _clearIfUserChanged(user.id);
    final deviceId = await getDeviceId();
    await _registerDevice(user.id, deviceId);
    await _saveSession(user, deviceId);
    return user;
  }

  /// Password login for a new device.
  Future<AppUser> loginWithPassword(AppUser user, String password) async {
    final row = await _fetchUserByPhone(user.phone);
    if (row == null) throw const PhoneNotFoundException();

    final storedHash = row['password_hash'] as String;
    if (storedHash != hashPassword(password)) throw const WrongPasswordException();

    await _clearIfUserChanged(user.id);
    final deviceId = await getDeviceId();
    await _registerDevice(user.id, deviceId);
    await _saveSession(user, deviceId);
    return user;
  }

  /// Register a brand-new user, then log them in.
  Future<AppUser> register(String phone, String password, String name) async {
    final existing = await _fetchUserByPhone(phone);
    if (existing != null) throw const PhoneAlreadyExistsException();

    final id = const Uuid().v4();
    final user = AppUser(id: id, phone: phone, name: name, createdAt: DateTime.now());

    await _db.from('app_users').insert({
      'id': id,
      'phone': phone,
      'password_hash': hashPassword(password),
      'name': name,
    });

    await _clearIfUserChanged(id);
    final deviceId = await getDeviceId();
    await _registerDevice(id, deviceId);
    await _saveSession(user, deviceId);
    return user;
  }

  /// Re-login on the same device after logout (phone only, device already registered).
  Future<AppUser> quickLogin(String phone) async {
    final row = await _fetchUserByPhone(phone);
    if (row == null) throw const PhoneNotFoundException();

    final user = AppUser.fromMap(row);
    final deviceId = await getDeviceId();
    final known = await _isDeviceRegistered(user.id, deviceId);
    if (!known) throw AuthException('Device not recognised. Please enter your password.');

    await _registerDevice(user.id, deviceId);
    await _saveSession(user, deviceId);
    return user;
  }
}
