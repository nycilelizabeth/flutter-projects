import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:festflow/core/constants/app_constants.dart';
import 'package:festflow/core/network/api_client.dart';
import 'package:festflow/core/services/local_user_service.dart';
import 'package:festflow/data/models/models.dart';

enum AuthStatus { initial, loading, authenticated, unauthenticated, error }

class AuthProvider extends ChangeNotifier {
  AuthStatus _status = AuthStatus.initial;
  UserModel?       _user;
  FestivalModel?   _festival;
  AppConfigModel?  _config;
  String?          _token;
  String?          _error;

  // Navigator key for auto-logout navigation
  static final navigatorKey = GlobalKey<NavigatorState>();

  AuthStatus     get status    => _status;
  UserModel?     get user      => _user;
  FestivalModel? get festival  => _festival;
  AppConfigModel?get config    => _config;
  String?        get token     => _token;
  String?        get error     => _error;

  bool get isAuthenticated => _status == AuthStatus.authenticated;
  bool get isAdmin         => _user?.isAdmin ?? false;
  bool get isSuperAdmin    => _user?.isSuperAdmin ?? false;

  AuthProvider() {
    // Silent re-login: called automatically when token expires mid-session
    ApiClient.onTokenExpired = _silentReLogin;

    // Force logout: only called when silent re-login also fails
    ApiClient.onUnauthorized = _handleForceLogout;
  }

  // ── Init: restore session from SharedPreferences ──────────────────────────
  Future<void> init() async {
    final prefs    = await SharedPreferences.getInstance();
    final tokenVal = prefs.getString(AppConstants.tokenKey);
    final userJson = prefs.getString(AppConstants.userKey);
    final festJson = prefs.getString(AppConstants.festivalKey);

    if (tokenVal != null && userJson != null) {
      _token    = tokenVal;
      _user     = UserModel.fromJson(jsonDecode(userJson));
      _festival = festJson != null ? FestivalModel.fromJson(jsonDecode(festJson)) : null;
      // config is not persisted (no toJson) — restored on next silent re-login
      ApiClient.setToken(tokenVal);
      _status = AuthStatus.authenticated;
    } else {
      _status = AuthStatus.unauthenticated;
    }
    notifyListeners();
  }

  // ── Login ─────────────────────────────────────────────────────────────────
  Future<bool> login(String username, String password) async {
    _status = AuthStatus.loading;
    _error  = null;
    notifyListeners();

    try {
      final response = await ApiClient.post(AppConstants.loginEndpoint, {
        'username': username,
        'password': password,
      });

      debugPrint('LOGIN RAW RESPONSE: ${response.data}');

      if (response.success && response.data != null) {
        final raw     = response.data!;
        final dataMap = raw.containsKey('data') && raw['data'] is Map
            ? raw['data'] as Map<String, dynamic>
            : raw;

        _token = dataMap['token']?.toString();

        if (_token == null || _token!.isEmpty) {
          _error  = 'No token received from server';
          _status = AuthStatus.error;
          notifyListeners();
          return false;
        }

        if (dataMap['user']     != null) _user     = UserModel.fromJson(dataMap['user']     as Map<String, dynamic>);
        if (dataMap['festival'] != null) _festival = FestivalModel.fromJson(dataMap['festival'] as Map<String, dynamic>);
        if (dataMap['config']   != null) _config   = AppConfigModel.fromJson(dataMap['config']   as Map<String, dynamic>);

        ApiClient.setToken(_token!);

        // Persist session + credentials for silent re-login
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(AppConstants.tokenKey,    _token!);
        await prefs.setString(AppConstants.usernameKey, username);
        await prefs.setString(AppConstants.passwordKey, password); // stored for silent re-login only
        if (_user     != null) await prefs.setString(AppConstants.userKey,     jsonEncode(_user!.toJson()));
        if (_festival != null) await prefs.setString(AppConstants.festivalKey, jsonEncode(_festival!.toJson()));
        // AppConfigModel has no toJson — config is re-fetched on next login/re-login

        _status = AuthStatus.authenticated;
        notifyListeners();
        return true;

      } else {
        // ── API failed → try local user store ─────────────────────────────
        return await _tryLocalLogin(username, password);
      }
    } catch (e, stack) {
      debugPrint('LOGIN EXCEPTION: $e\n$stack');
      // Network/unexpected error → still try local users
      return await _tryLocalLogin(username, password);
    }
  }

  // ── Local-user fallback ───────────────────────────────────────────────────
  // Called when the API is unreachable or returns an error.
  // Authenticates against users stored by LocalUserService (SharedPreferences).
  Future<bool> _tryLocalLogin(String username, String password) async {
    debugPrint('Trying local user login for $username...');
    final localUser = await LocalUserService.authenticate(username, password);
    if (localUser == null) {
      _error  = 'Invalid username or password.';
      _status = AuthStatus.error;
      notifyListeners();
      return false;
    }

    // Build a minimal UserModel so the rest of the app works normally
    // LocalUser.id is a timestamp string — parse to int, fallback to 0
    _user = UserModel(
      id:       int.tryParse(localUser.id) ?? 0,
      name:     localUser.name,
      username: localUser.username,
      role:     localUser.role,
    );
    _token    = null;   // no API token for local users
    _festival = null;   // no festival data offline

    // Persist session so the app restores correctly on restart
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.usernameKey, username);
    await prefs.setString(AppConstants.passwordKey, password);
    await prefs.setString(AppConstants.userKey, jsonEncode(_user!.toJson()));
    // Store a placeholder token so init() recognises the session as valid
    const localToken = '__local__';
    _token = localToken;
    await prefs.setString(AppConstants.tokenKey, localToken);

    _status = AuthStatus.authenticated;
    notifyListeners();
    debugPrint('Local login SUCCESS for ${localUser.username} (${localUser.role})');
    return true;
  }

  // ── Silent re-login: called automatically when token expires ──────────────
  // Returns true if successful (ApiClient will retry the original request)
  // Returns false if credentials missing or login fails (triggers force logout)
  Future<bool> _silentReLogin() async {
    try {
      final prefs    = await SharedPreferences.getInstance();
      final username = prefs.getString(AppConstants.usernameKey);
      final password = prefs.getString(AppConstants.passwordKey);

      if (username == null || password == null) return false;

      debugPrint('Silent re-login for $username...');

      final response = await ApiClient.post(AppConstants.loginEndpoint, {
        'username': username,
        'password': password,
      });

      if (response.success && response.data != null) {
        final raw     = response.data!;
        final dataMap = raw.containsKey('data') && raw['data'] is Map
            ? raw['data'] as Map<String, dynamic>
            : raw;

        final newToken = dataMap['token']?.toString();
        if (newToken == null || newToken.isEmpty) return false;

        _token = newToken;
        ApiClient.setToken(newToken);
        await prefs.setString(AppConstants.tokenKey, newToken);

        debugPrint('Silent re-login SUCCESS. New token obtained.');
        return true;
      }

      debugPrint('Silent re-login FAILED: ${response.error}');
      return false;
    } catch (e) {
      debugPrint('Silent re-login EXCEPTION: $e');
      return false;
    }
  }

  // ── Force logout: only when silent re-login also fails ───────────────────
  void _handleForceLogout() {
    _clearSession();
    _error  = 'Your session has expired. Please log in again.';
    _status = AuthStatus.unauthenticated;
    notifyListeners();

    // Navigate to login and clear all routes
    navigatorKey.currentState?.pushNamedAndRemoveUntil('/login', (route) => false);
  }

  // ── Logout: user-initiated ────────────────────────────────────────────────
  Future<void> logout() async {
    await _clearSession();
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  Future<void> _clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    // Remove token but keep username/password for potential future silent re-login
    // Only remove everything on explicit logout
    await prefs.remove(AppConstants.tokenKey);
    await prefs.remove(AppConstants.userKey);
    await prefs.remove(AppConstants.festivalKey);
    await prefs.remove(AppConstants.configKey);
    await prefs.remove(AppConstants.usernameKey);
    await prefs.remove(AppConstants.passwordKey);
    ApiClient.clearToken();
    _token    = null;
    _user     = null;
    _festival = null;
    _config   = null;
    _error    = null;
  }
}