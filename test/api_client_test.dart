import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/core/network/auth_interceptor.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Keeps tokens in memory instead of the platform's secure storage.
class _MemoryInterceptor extends AuthInterceptor {
  _MemoryInterceptor({this.token, this.refreshToken});

  String? token;
  String? refreshToken;

  @override
  Future<String?> getToken() async => token;

  @override
  Future<String?> getRefreshToken() async => refreshToken;

  @override
  Future<void> saveToken(String token, String? refreshToken) async {
    this.token = token;
    if (refreshToken != null) this.refreshToken = refreshToken;
  }
}

http.Response _json(int status, Map<String, dynamic> body) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

void main() {
  test('refreshes an expired access token and retries the request', () async {
    final calls = <String>[];
    final client = MockClient((request) async {
      calls.add(
        '${request.method} ${request.url.path} '
        '${request.headers['Authorization'] ?? '-'}',
      );
      if (request.url.path.endsWith('/auth/refresh')) {
        expect(jsonDecode(request.body), {'refresh_token': 'refresh-1'});
        return _json(200, {
          'access_token': 'access-2',
          'refresh_token': 'refresh-2',
        });
      }
      if (request.headers['Authorization'] == 'Bearer access-2') {
        return _json(200, {'ok': true});
      }
      return _json(401, {'detail': 'Invalid or expired token'});
    });
    final interceptor = _MemoryInterceptor(
      token: 'access-1',
      refreshToken: 'refresh-1',
    );

    final response = await ApiClient(
      client: client,
      interceptor: interceptor,
    ).get('/users/stats', requireAuth: true);

    expect(response.statusCode, 200);
    expect(calls, [
      'GET /api/v1/users/stats Bearer access-1',
      'POST /api/v1/auth/refresh -',
      'GET /api/v1/users/stats Bearer access-2',
    ]);
    expect(interceptor.token, 'access-2');
    expect(interceptor.refreshToken, 'refresh-2');
  });

  test('gives up with the 401 when the refresh token is rejected', () async {
    var statsCalls = 0;
    final client = MockClient((request) async {
      if (request.url.path.endsWith('/auth/refresh')) {
        return _json(401, {'detail': 'Invalid or expired refresh token'});
      }
      statsCalls++;
      return _json(401, {'detail': 'Invalid or expired token'});
    });

    final response = await ApiClient(
      client: client,
      interceptor: _MemoryInterceptor(token: 'old', refreshToken: 'bad'),
    ).get('/users/stats', requireAuth: true);

    expect(response.statusCode, 401);
    expect(statsCalls, 1, reason: 'must not retry without a new session');
  });

  test('does not try to refresh for guests or public requests', () async {
    final paths = <String>[];
    final client = MockClient((request) async {
      paths.add(request.url.path);
      return _json(401, {'detail': 'nope'});
    });

    final guest = await ApiClient(
      client: client,
      interceptor: _MemoryInterceptor(),
    ).get('/users/stats', requireAuth: true);
    final public = await ApiClient(
      client: client,
      interceptor: _MemoryInterceptor(refreshToken: 'refresh-1'),
    ).get('/leaderboard');

    expect(guest.statusCode, 401);
    expect(public.statusCode, 401);
    expect(paths.any((p) => p.endsWith('/auth/refresh')), isFalse);
  });
}
