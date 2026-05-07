// lib/core/services/local_user_service.dart
//
// Stores users locally in SharedPreferences.
// Super Admin creates / resets passwords here.
// AuthProvider checks this service as a fallback when the API is unavailable
// (or as the primary login for locally-created accounts).

import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:festflow/core/constants/app_constants.dart';

// ── Model ─────────────────────────────────────────────────────────────────────
class LocalUser {
  final String id;        // unique — millisecondsSinceEpoch string
  final String name;
  final String username;  // must be unique
  final String role;      // SUPER_ADMIN | ADMIN | VOLUNTEER | ENTRY_VOLUNTEER | ENTRY_INFO_VOLUNTEER
  final String passwordHash; // SHA-256 of password
  final bool   isActive;

  LocalUser({
    required this.id,
    required this.name,
    required this.username,
    required this.role,
    required this.passwordHash,
    this.isActive = true,
  });

  bool get isSuperAdmin => role == AppConstants.roleSuperAdmin;
  bool get isAdmin      => role == AppConstants.roleAdmin || isSuperAdmin;
  bool get isVolunteer  => role.contains('VOLUNTEER');

  Map<String, dynamic> toJson() => {
    'id':            id,
    'name':          name,
    'username':      username,
    'role':          role,
    'password_hash': passwordHash,
    'is_active':     isActive,
  };

  factory LocalUser.fromJson(Map<String, dynamic> j) => LocalUser(
    id:           j['id']?.toString()           ?? '',
    name:         j['name']?.toString()         ?? '',
    username:     j['username']?.toString()     ?? '',
    role:         j['role']?.toString()         ?? AppConstants.roleVolunteer,
    passwordHash: j['password_hash']?.toString() ?? '',
    isActive:     j['is_active'] as bool?       ?? true,
  );

  LocalUser copyWith({
    String? name,
    String? role,
    String? passwordHash,
    bool?   isActive,
  }) => LocalUser(
    id:           id,
    name:         name          ?? this.name,
    username:     username,
    role:         role          ?? this.role,
    passwordHash: passwordHash  ?? this.passwordHash,
    isActive:     isActive      ?? this.isActive,
  );
}

// ── Service ───────────────────────────────────────────────────────────────────
class LocalUserService {
  static const _key = 'local_users_v1';

  // ── Hash ──────────────────────────────────────────────────────────────────
  static String hashPassword(String password) {
    final bytes = utf8.encode(password);
    return sha256.convert(bytes).toString();
  }

  static bool checkPassword(String password, String hash) =>
      hashPassword(password) == hash;

  // ── Read ──────────────────────────────────────────────────────────────────
  static Future<List<LocalUser>> getUsers() async {
    final prefs = await SharedPreferences.getInstance();
    final raw   = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => LocalUser.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  // ── Find by username (for login) ──────────────────────────────────────────
  static Future<LocalUser?> findByUsername(String username) async {
    final users = await getUsers();
    try {
      return users.firstWhere(
        (u) => u.username.toLowerCase() == username.toLowerCase(),
      );
    } catch (_) {
      return null;
    }
  }

  // ── Authenticate (login fallback) ─────────────────────────────────────────
  static Future<LocalUser?> authenticate(
      String username, String password) async {
    final user = await findByUsername(username);
    if (user == null || !user.isActive) return null;
    if (!checkPassword(password, user.passwordHash)) return null;
    return user;
  }

  // ── Create ────────────────────────────────────────────────────────────────
  /// Returns null on success, or an error string.
  static Future<String?> addUser({
    required String name,
    required String username,
    required String role,
    required String password,
  }) async {
    if (name.trim().isEmpty)     return 'Name is required.';
    if (username.trim().isEmpty) return 'Username is required.';
    if (password.length < 4)     return 'Password must be at least 4 characters.';

    final existing = await findByUsername(username.trim());
    if (existing != null)        return 'Username already exists.';

    final users = await getUsers();
    users.add(LocalUser(
      id:           DateTime.now().millisecondsSinceEpoch.toString(),
      name:         name.trim(),
      username:     username.trim().toLowerCase(),
      role:         role,
      passwordHash: hashPassword(password),
    ));
    await _save(users);
    return null; // success
  }

  // ── Reset password ────────────────────────────────────────────────────────
  /// Returns null on success, or an error string.
  static Future<String?> resetPassword(
      String userId, String newPassword) async {
    if (newPassword.length < 4) return 'Password must be at least 4 characters.';
    final users = await getUsers();
    final idx   = users.indexWhere((u) => u.id == userId);
    if (idx == -1)              return 'User not found.';
    users[idx] = users[idx].copyWith(passwordHash: hashPassword(newPassword));
    await _save(users);
    return null;
  }

  // ── Toggle active ─────────────────────────────────────────────────────────
  static Future<void> setActive(String userId, bool active) async {
    final users = await getUsers();
    final idx   = users.indexWhere((u) => u.id == userId);
    if (idx == -1) return;
    users[idx] = users[idx].copyWith(isActive: active);
    await _save(users);
  }

  // ── Delete ────────────────────────────────────────────────────────────────
  static Future<void> deleteUser(String userId) async {
    final users = await getUsers();
    users.removeWhere((u) => u.id == userId);
    await _save(users);
  }

  // ── Persist ───────────────────────────────────────────────────────────────
  static Future<void> _save(List<LocalUser> users) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _key, jsonEncode(users.map((u) => u.toJson()).toList()));
  }
}