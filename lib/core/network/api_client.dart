import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import 'auth_interceptor.dart';

class ApiClient {
  ApiClient({http.Client? client, AuthInterceptor? interceptor})
    : _client = client ?? http.Client(),
      _interceptor = interceptor ?? AuthInterceptor();

  static const _timeout = Duration(seconds: 15);

  final http.Client _client;
  final AuthInterceptor _interceptor;

  AuthInterceptor get interceptor => _interceptor;

  String get baseUrl => ApiConfig.baseUrl;

  Future<http.Response> get(
    String path, {
    Map<String, String>? headers,
    bool requireAuth = false,
  }) {
    final uri = Uri.parse('$baseUrl$path');
    return _send(
      (allHeaders) => _client.get(uri, headers: allHeaders),
      headers: headers,
      requireAuth: requireAuth,
    );
  }

  Future<http.Response> post(
    String path, {
    Map<String, String>? headers,
    dynamic body,
    bool requireAuth = false,
  }) {
    final uri = Uri.parse('$baseUrl$path');
    return _send(
      (allHeaders) =>
          _client.post(uri, headers: allHeaders, body: jsonEncode(body)),
      headers: headers,
      requireAuth: requireAuth,
    );
  }

  Future<http.Response> put(
    String path, {
    Map<String, String>? headers,
    dynamic body,
    bool requireAuth = false,
  }) {
    final uri = Uri.parse('$baseUrl$path');
    return _send(
      (allHeaders) =>
          _client.put(uri, headers: allHeaders, body: jsonEncode(body)),
      headers: headers,
      requireAuth: requireAuth,
    );
  }

  Future<http.Response> delete(
    String path, {
    Map<String, String>? headers,
    bool requireAuth = false,
  }) {
    final uri = Uri.parse('$baseUrl$path');
    return _send(
      (allHeaders) => _client.delete(uri, headers: allHeaders),
      headers: headers,
      requireAuth: requireAuth,
    );
  }

  /// Sends a request and, for an authenticated call rejected with 401 (an
  /// expired access token), trades the stored refresh token for a new session
  /// and retries once.
  Future<http.Response> _send(
    Future<http.Response> Function(Map<String, String> headers) send, {
    Map<String, String>? headers,
    required bool requireAuth,
  }) async {
    var allHeaders = await _buildHeaders(
      headers: headers,
      requireAuth: requireAuth,
    );
    var response = await send(allHeaders).timeout(_timeout);

    if (response.statusCode == 401 && requireAuth && await _refreshSession()) {
      allHeaders = await _buildHeaders(headers: headers, requireAuth: true);
      response = await send(allHeaders).timeout(_timeout);
    }
    return response;
  }

  Future<bool> _refreshSession() async {
    final refreshToken = await _interceptor.getRefreshToken();
    if (refreshToken == null) return false;

    try {
      final response = await _client
          .post(
            Uri.parse('$baseUrl/auth/refresh'),
            headers: const {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({'refresh_token': refreshToken}),
          )
          .timeout(_timeout);
      if (response.statusCode != 200) return false;

      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map<String, dynamic>) return false;
      final accessToken = decoded['access_token'];
      if (accessToken is! String || accessToken.isEmpty) return false;

      await _interceptor.saveToken(
        accessToken,
        decoded['refresh_token'] as String?,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, String>> _buildHeaders({
    Map<String, String>? headers,
    bool requireAuth = false,
  }) async {
    final result = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      ...?headers,
    };

    if (requireAuth) {
      final token = await _interceptor.getToken();
      if (token != null) {
        result['Authorization'] = 'Bearer $token';
      }
    }

    return result;
  }

  void close() => _client.close();
}
