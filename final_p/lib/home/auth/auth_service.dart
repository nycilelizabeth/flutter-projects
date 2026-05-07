import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

// ─── USER MODEL ───────────────────────────────────────────────────────────────

class AppUser {
  final int id;
  final String name;
  final String email;
  final String phone;
  final String city;
  final String userType;
  final String registrationCode;
  final String qrToken;

  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.city,
    required this.userType,
    required this.registrationCode,
    required this.qrToken,
  });

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
        id: int.tryParse(json['id'].toString()) ?? 0,
        name: json['name']?.toString() ?? '',
        email: json['email']?.toString() ?? '',
        phone: json['phone']?.toString() ?? '',
        city: json['city']?.toString() ?? '',
        userType: json['user_type']?.toString() ?? '',
        registrationCode: json['registration_code']?.toString() ?? '',
        qrToken: json['qr_token']?.toString() ?? '',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'phone': phone,
        'city': city,
        'user_type': userType,
        'registration_code': registrationCode,
        'qr_token': qrToken,
      };

  String get initials {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    }
    return name.isNotEmpty ? name[0].toUpperCase() : 'U';
  }
}

// ─── AUTH SERVICE ─────────────────────────────────────────────────────────────

class AuthService {
  static const String _baseUrl = 'https://api.bookbrahmalitfest.in';
  static const String _userKey = 'bblf_user';
  static const String _loggedInKey = 'bblf_logged_in';

  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  AppUser? _currentUser;
  AppUser? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;

  // ── POST — sends as form-encoded so PHP reads it from $_POST ──
  Future<Map<String, dynamic>> _post(
      String action, Map<String, dynamic> body) async {
    final uri = Uri.parse('$_baseUrl/app/auth.php?action=$action');

    http.Response response;
    try {
      response = await http.post(
        uri,
        headers: {
          'Content-Type': 'application/x-www-form-urlencoded',
          'Accept': 'application/json',
        },
        body: body.map((k, v) {
          if (v is List) return MapEntry(k, jsonEncode(v)); // send as JSON array string e.g. ["English","Hindi"]
          return MapEntry(k, v.toString());
        }),
      );
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }

    debugPrint('[Auth] $action -> ${response.statusCode} | ${response.body}');

    if (response.statusCode != 200) {
      return {
        'success': false,
        'message': 'Server error (${response.statusCode}). Please try again.',
      };
    }

    final raw = response.body.trim();
    if (raw.isEmpty) {
      return {'success': false, 'message': 'Empty response from server.'};
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return decoded;
      return {'success': false, 'message': 'Unexpected response format.'};
    } catch (_) {
      return {
        'success': false,
        'message': 'Server error: ${raw.length > 300 ? raw.substring(0, 300) : raw}',
      };
    }
  }

  Future<AppUser?> loadSavedUser() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final loggedIn = prefs.getBool(_loggedInKey) ?? false;
      if (!loggedIn) return null;
      final userJson = prefs.getString(_userKey);
      if (userJson == null) return null;
      _currentUser = AppUser.fromJson(jsonDecode(userJson));
      return _currentUser;
    } catch (_) {
      return null;
    }
  }

  Future<void> _saveUser(AppUser user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userKey, jsonEncode(user.toJson()));
    await prefs.setBool(_loggedInKey, true);
    _currentUser = user;
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_userKey);
    await prefs.setBool(_loggedInKey, false);
    _currentUser = null;
  }

  Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
    required String phone,
    required String city,
    required String userType,
    required List<String> languages,
  }) async {
    try {
      final data = await _post('register', {
        'name': name,
        'email': email,
        'password': password,
        'phone': phone,
        'city': city,
        'festival': 'BBLF2026',
        'user_type': userType,
        'languages': languages,
      });

      if (data['success'] == true) {
        return {
          'success': true,
          'user_id': int.tryParse(data['user_id'].toString()) ?? 0,
          'festival_id': int.tryParse(data['festival_id'].toString()) ?? 0,
          'registration_code': data['registration_code']?.toString() ?? '',
        };
      }
      return {
        'success': false,
        'message': data['message']?.toString() ?? 'Registration failed',
      };
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<bool> updateProfile({
    required int userId,
    required int festivalId,
    required String ageGroup,
    required List<String> interests,
    required String heardFrom,
    required String attendsWith,
  }) async {
    try {
      final data = await _post('update_profile', {
        'user_id': userId,
        'festival_id': festivalId,
        'age_group': ageGroup,
        'interests': interests,
        'heard_from': heardFrom,
        'attends_with': attendsWith,
      });
      return data['success'] == true;
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    try {
      final data = await _post('login', {
        'email': email,
        'password': password,
      });

      if (data['success'] == true && data['user'] != null) {
        final user = AppUser.fromJson(data['user'] as Map<String, dynamic>);
        await _saveUser(user);
        return {'success': true, 'user': user};
      }
      return {
        'success': false,
        'message': data['message']?.toString() ?? 'Login failed',
      };
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }
}