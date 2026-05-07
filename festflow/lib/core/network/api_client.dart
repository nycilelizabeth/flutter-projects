import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:festflow/core/constants/app_constants.dart';

class ApiResponse<T> {
  final T? data;
  final String? error;
  final int statusCode;

  ApiResponse({this.data, this.error, required this.statusCode});

  bool get success => error == null && data != null;
}

class ApiClient {
  static String? _token;

  // Called by AuthProvider when token expires — triggers silent re-login
  static Future<bool> Function()? onTokenExpired;

  // Called only when re-login also fails — forces logout to login screen
  static VoidCallback? onUnauthorized;

  static void setToken(String token) => _token = token;
  static void clearToken() => _token = null;

  static Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
    if (_token != null) 'Authorization': 'Bearer $_token',
  };

  static bool _isSuccess(dynamic status) =>
      status == true || status == 'true' || status == 1 || status == '1';

  // Check if response body indicates token expired
  static bool _isTokenExpired(Map<String, dynamic> data) {
    if (_isSuccess(data['status'])) return false;
    final msg = data['message']?.toString().toLowerCase() ?? '';
    return msg.contains('token expired') ||
        msg.contains('token invalid') ||
        msg.contains('unauthorized') ||
        msg.contains('unauthenticated') ||
        msg.contains('user record not found');
  }

  static Future<ApiResponse<Map<String, dynamic>>> post(
    String endpoint,
    Map<String, dynamic> body, {
    bool isRetry = false,
  }) async {
    try {
      final uri = Uri.parse('${AppConstants.baseUrl}$endpoint');
      debugPrint('POST $uri');

      final response = await http
          .post(uri, headers: _headers, body: jsonEncode(body))
          .timeout(const Duration(seconds: 20));

      debugPrint('RESPONSE ${response.statusCode}: ${response.body}');

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        return ApiResponse(error: 'Unexpected response format', statusCode: response.statusCode);
      }

      // Token expired — try silent re-login once
      if (_isTokenExpired(decoded) && !isRetry) {
        final refreshed = await onTokenExpired?.call() ?? false;
        if (refreshed) {
          // Retry original request with new token
          return post(endpoint, body, isRetry: true);
        } else {
          // Re-login failed — force logout
          onUnauthorized?.call();
          return ApiResponse(error: 'Session expired. Please log in again.', statusCode: 401);
        }
      }

      if (_isSuccess(decoded['status'])) {
        return ApiResponse(data: decoded, statusCode: response.statusCode);
      }

      return ApiResponse(
        error: decoded['message']?.toString() ?? 'Error ${response.statusCode}',
        statusCode: response.statusCode,
      );
    } on Exception catch (e) {
      debugPrint('POST EXCEPTION: $e');
      return ApiResponse(error: 'Network error: $e', statusCode: 0);
    }
  }

  static Future<ApiResponse<Map<String, dynamic>>> get(
    String endpoint, {
    bool isRetry = false,
  }) async {
    try {
      final uri = Uri.parse('${AppConstants.baseUrl}$endpoint');
      debugPrint('GET $uri');

      final response = await http
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 20));

      debugPrint('RESPONSE ${response.statusCode}: ${response.body}');

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        return ApiResponse(error: 'Unexpected response format', statusCode: response.statusCode);
      }

      // Token expired — try silent re-login once
      if (_isTokenExpired(decoded) && !isRetry) {
        final refreshed = await onTokenExpired?.call() ?? false;
        if (refreshed) {
          return get(endpoint, isRetry: true);
        } else {
          onUnauthorized?.call();
          return ApiResponse(error: 'Session expired. Please log in again.', statusCode: 401);
        }
      }

      if (_isSuccess(decoded['status'])) {
        return ApiResponse(data: decoded, statusCode: response.statusCode);
      }

      return ApiResponse(
        error: decoded['message']?.toString() ?? 'Error ${response.statusCode}',
        statusCode: response.statusCode,
      );
    } on Exception catch (e) {
      debugPrint('GET EXCEPTION: $e');
      return ApiResponse(error: 'Network error: $e', statusCode: 0);
    }
  }
}