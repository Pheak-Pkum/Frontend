import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/config/api_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/auth_interceptor.dart';
import '../domain/progress_models.dart';

/// The request needs a signed-in player and there is none (or the session expired).
class NotSignedInException implements Exception {
  const NotSignedInException();

  @override
  String toString() => 'Sign in to see your progress.';
}

class ProgressService {
  ProgressService({http.Client? client, AuthInterceptor? interceptor})
    : _apiClient = ApiClient(client: client, interceptor: interceptor);

  final ApiClient _apiClient;

  Future<List<LevelProgress>> getLevelProgress() async {
    final response = await _apiClient.get('/users/progress', requireAuth: true);
    final decoded = _decode(response, 'level progress');
    if (decoded is! List) {
      throw const FormatException('Level progress must be a JSON list.');
    }
    return decoded
        .map(
          (item) =>
              LevelProgress.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList(growable: false);
  }

  Future<MyRank> getMyRank() async {
    final response = await _apiClient.get('/leaderboard/me', requireAuth: true);
    final decoded = _decode(response, 'your rank');
    if (decoded is! Map) {
      throw const FormatException('Rank must be a JSON object.');
    }
    return MyRank.fromJson(Map<String, dynamic>.from(decoded));
  }

  dynamic _decode(http.Response response, String what) {
    if (response.statusCode == 401) throw const NotSignedInException();
    if (response.statusCode != 200) {
      throw http.ClientException(
        'Unable to load $what (HTTP ${response.statusCode}).',
        Uri.parse(ApiConfig.baseUrl),
      );
    }
    return jsonDecode(utf8.decode(response.bodyBytes));
  }

  void close() => _apiClient.close();
}
