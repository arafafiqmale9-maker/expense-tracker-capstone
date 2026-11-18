import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import 'api_config.dart';

class AuthService {
  AuthService._();

  static final AuthService instance = AuthService._();

  static const String _tokenKey = 'spendwise_access_token';

  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  String? _accessToken;

  String? get accessToken {
    final token = _accessToken;

    if (token == null || token.isEmpty) {
      return null;
    }

    if (_isTokenExpired(token)) {
      return null;
    }

    return token;
  }

  bool get isLoggedIn => accessToken != null;

  bool get hasExpiredSession {
    final token = _accessToken;

    return token != null && token.isNotEmpty && _isTokenExpired(token);
  }

  // Restore and validate the saved login.
  Future<void> restoreSession() async {
    try {
      final savedToken = await _storage.read(key: _tokenKey);

      if (savedToken == null || savedToken.isEmpty) {
        _accessToken = null;
        return;
      }

      if (_isTokenExpired(savedToken)) {
        await _storage.delete(key: _tokenKey);
        _accessToken = null;
        return;
      }

      _accessToken = savedToken;
    } catch (_) {
      _accessToken = null;
    }
  }

  // Check the expiration time of a JWT.
  bool _isTokenExpired(String token) {
    try {
      final parts = token.split('.');

      if (parts.length != 3) {
        return true;
      }

      final payload = utf8.decode(
        base64Url.decode(base64Url.normalize(parts[1])),
      );

      final data = jsonDecode(payload) as Map<String, dynamic>;
      final expiry = data['exp'];

      if (expiry is! num) {
        return true;
      }

      final expiryTime = DateTime.fromMillisecondsSinceEpoch(
        expiry.toInt() * 1000,
        isUtc: true,
      );

      return !DateTime.now().toUtc().isBefore(expiryTime);
    } catch (_) {
      return true;
    }
  }

  // Login using the existing FastAPI endpoint.
  Future<void> login({required String email, required String password}) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/auth/login');

    try {
      final response = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'email': email.trim(), 'password': password}),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;

        final token = data['access_token'] as String?;

        if (token == null || token.isEmpty) {
          throw Exception('The server did not return an access token.');
        }

        if (_isTokenExpired(token)) {
          throw Exception('The server returned an invalid or expired token.');
        }

        await _storage.write(key: _tokenKey, value: token);

        _accessToken = token;
        return;
      }

      if (response.statusCode == 401) {
        throw Exception('Invalid email or password.');
      }

      throw Exception('Login failed. Server returned ${response.statusCode}.');
    } catch (error) {
      if (error is Exception && error.toString().contains('Invalid email')) {
        rethrow;
      }

      throw Exception('Unable to log in: $error');
    }
  }

  // Register using the existing FastAPI endpoint.
  Future<void> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/auth/register');

    final response = await http
        .post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'full_name': fullName.trim(),
            'email': email.trim(),
            'password': password,
          }),
        )
        .timeout(const Duration(seconds: 15));

    if (response.statusCode == 201) {
      return;
    }

    if (response.statusCode == 409) {
      throw Exception('This email is already registered.');
    }

    if (response.statusCode == 422) {
      throw Exception('Please check your registration details.');
    }

    throw Exception(
      'Registration failed. Server returned ${response.statusCode}.',
    );
  }

  // Clear the saved login.
  Future<void> logout() async {
    _accessToken = null;
    await _storage.delete(key: _tokenKey);
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final token = accessToken;

    if (token == null) {
      throw Exception('Your session has expired. Please log in again.');
    }

    final uri = Uri.parse('${ApiConfig.baseUrl}/auth/change-password');

    http.Response response;

    try {
      response = await http
          .put(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode({
              'current_password': currentPassword,
              'new_password': newPassword,
            }),
          )
          .timeout(const Duration(seconds: 15));
    } catch (_) {
      throw Exception('Unable to contact the server. Check your connection.');
    }

    if (response.statusCode == 200 || response.statusCode == 204) {
      return;
    }

    if (response.statusCode == 401) {
      throw Exception('Incorrect current password or expired session.');
    }

    if (response.statusCode == 404 || response.statusCode == 405) {
      throw Exception('Password change is not available on the server yet.');
    }

    if (response.statusCode == 422) {
      throw Exception(
        'The new password does not meet the server requirements.',
      );
    }

    throw Exception('Password change failed (HTTP ${response.statusCode}).');
  }

  Future<void> requestPasswordReset({required String email}) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/auth/forgot-password');

    http.Response response;

    try {
      response = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'email': email.trim()}),
          )
          .timeout(const Duration(seconds: 15));
    } catch (_) {
      throw Exception('Unable to contact the server. Check your connection.');
    }

    if (response.statusCode == 200 ||
        response.statusCode == 202 ||
        response.statusCode == 204) {
      return;
    }

    if (response.statusCode == 404 || response.statusCode == 405) {
      throw Exception('Password reset is not available on the server yet.');
    }

    if (response.statusCode == 429) {
      throw Exception('Too many requests. Please wait before trying again.');
    }

    throw Exception(
      'Unable to request a password reset. '
      'Please try again later.',
    );
  }

  Future<void> resetPassword({
    required String resetToken,
    required String newPassword,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/auth/reset-password');

    http.Response response;

    try {
      response = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'reset_token': resetToken.trim(),
              'new_password': newPassword,
            }),
          )
          .timeout(const Duration(seconds: 15));
    } catch (_) {
      throw Exception('Unable to contact the server. Check your connection.');
    }

    if (response.statusCode == 200 || response.statusCode == 204) {
      return;
    }

    if (response.statusCode == 400 ||
        response.statusCode == 401 ||
        response.statusCode == 403 ||
        response.statusCode == 422) {
      throw Exception(
        'Invalid or expired verification code, '
        'or the new password does not meet the requirements.',
      );
    }

    if (response.statusCode == 404 || response.statusCode == 405) {
      throw Exception('Password reset is not available on the server yet.');
    }

    if (response.statusCode == 429) {
      throw Exception('Too many attempts. Please try again later.');
    }

    throw Exception('Password reset failed. Please try again.');
  }
}
