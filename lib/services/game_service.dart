import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/config/api_config.dart';
import '../core/network/api_client.dart';
import '../core/network/auth_interceptor.dart';
import '../features/levels/domain/game_level.dart';
import '../models/game_models.dart';

class GameService {
  GameService({http.Client? client, AuthInterceptor? interceptor})
    : _apiClient = ApiClient(client: client, interceptor: interceptor);

  final ApiClient _apiClient;

  /// The level list only carries summaries (no tiles, grid size or target), so
  /// it is read with the lenient [GameLevel.fromJson]; [getLevelDetail] has the
  /// full level.
  Future<List<GameLevel>> getLevels() async {
    final response = await _apiClient.get('/levels');

    if (response.statusCode != 200) {
      throw http.ClientException(
        'Unable to load levels (HTTP ${response.statusCode})',
        Uri.parse(ApiConfig.baseUrl),
      );
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! List) {
      throw const FormatException('Levels endpoint must return a JSON list');
    }

    return decoded
        .map(
          (item) => GameLevel.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList(growable: false);
  }

  Future<GameLevelDetail> getLevelDetail(int levelId) async {
    final response = await _apiClient.get('/levels/$levelId');

    if (response.statusCode == 404) {
      throw const FormatException('Level not found');
    }
    if (response.statusCode != 200) {
      throw http.ClientException(
        'Unable to load level detail (HTTP ${response.statusCode})',
        Uri.parse(ApiConfig.baseUrl),
      );
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid level detail format');
    }

    return GameLevelDetail.fromJson(decoded);
  }

  /// The Khmer dictionary. The game checks every tile pair against it.
  Future<List<WordEntry>> getWords() async {
    final response = await _apiClient.get('/levels/words');

    if (response.statusCode != 200) {
      throw http.ClientException(
        'Unable to load the Khmer dictionary (HTTP ${response.statusCode})',
        Uri.parse(ApiConfig.baseUrl),
      );
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! List) {
      throw const FormatException('Words endpoint must return a JSON list');
    }

    return decoded
        .map(
          (item) => WordEntry.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList(growable: false);
  }

  Future<Map<String, dynamic>> submitResult(GameResult result) async {
    final response = await _apiClient.post(
      '/game/results',
      body: result.toJson(),
      requireAuth: true,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Invalid submit result response');
      }
      return decoded;
    } else if (response.statusCode == 401) {
      throw AuthException('Authentication required');
    } else {
      throw http.ClientException(
        'Unable to submit result (HTTP ${response.statusCode})',
        Uri.parse(ApiConfig.baseUrl),
      );
    }
  }

  Future<UserStats> getUserStats() async {
    final response = await _apiClient.get('/users/stats', requireAuth: true);

    if (response.statusCode == 401) {
      throw AuthException('Authentication required');
    }
    if (response.statusCode != 200) {
      throw http.ClientException(
        'Unable to load user stats (HTTP ${response.statusCode})',
        Uri.parse(ApiConfig.baseUrl),
      );
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid user stats format');
    }

    return UserStats.fromJson(decoded);
  }

  Future<List<LeaderboardEntry>> getLeaderboard({int limit = 50}) async {
    final response = await _apiClient.get('/leaderboard?limit=$limit');

    if (response.statusCode != 200) {
      throw http.ClientException(
        'Unable to load leaderboard (HTTP ${response.statusCode})',
        Uri.parse(ApiConfig.baseUrl),
      );
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! List) {
      throw const FormatException(
        'Leaderboard endpoint must return a JSON list',
      );
    }

    return decoded
        .map(
          (item) =>
              LeaderboardEntry.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList(growable: false);
  }

  Future<Map<String, dynamic>> getUserProfile() async {
    final response = await _apiClient.get('/users/me', requireAuth: true);

    if (response.statusCode == 401) {
      throw AuthException('Authentication required');
    }
    if (response.statusCode != 200) {
      throw http.ClientException(
        'Unable to load user profile (HTTP ${response.statusCode})',
        Uri.parse(ApiConfig.baseUrl),
      );
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid user profile format');
    }

    return decoded;
  }

  Future<Map<String, dynamic>> updateUserProfile({
    String? fullName,
    String? email,
  }) async {
    final body = <String, dynamic>{};
    if (fullName != null) body['full_name'] = fullName;
    if (email != null) body['email'] = email;

    final response = await _apiClient.put(
      '/users/me',
      body: body,
      requireAuth: true,
    );

    if (response.statusCode == 401) {
      throw AuthException('Authentication required');
    }
    if (response.statusCode != 200) {
      throw http.ClientException(
        'Unable to update profile (HTTP ${response.statusCode})',
        Uri.parse(ApiConfig.baseUrl),
      );
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid update profile response');
    }

    return decoded;
  }

  void close() => _apiClient.close();

  Future<void> logMatchAttempt({
    int? userId,
    required int levelId,
    required String tileA,
    required String tileB,
    required String combinedWord,
    required String
    resultType, // "correct_category" | "wrong_category" | "invalid"
  }) async {
    try {
      await _apiClient.post(
        '/content/attempts',
        body: {
          'user_id': userId,
          'level_id': levelId,
          'tile_a': tileA,
          'tile_b': tileB,
          'combined_word': combinedWord,
          'result_type': resultType,
        },
      );
    } catch (_) {
      // Non-blocking: never interrupt gameplay if logging fails
    }
  }

  /// Checks whether a Khmer word exists in the Chuon Nath dictionary table.
  Future<bool> checkKhmerWord(String word) async {
    try {
      final encoded = Uri.encodeQueryComponent(word);
      final response = await _apiClient.get(
        '/content/dictionary/check?word=$encoded',
      );
      if (response.statusCode != 200) return false;
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      return decoded is Map<String, dynamic> && decoded['exists'] == true;
    } catch (_) {
      return false;
    }
  }

  Future<void> saveGuestResult(
    String guestId,
    Map<String, dynamic> payload,
  ) async {
    try {
      await _apiClient.post(
        '/game/guest-results',
        body: {'guest_id': guestId, ...payload},
      );
    } catch (_) {
      // Non-blocking: local GuestStorageService keeps the result for restore/merge.
    }
  }
}

class AuthException implements Exception {
  AuthException(this.message);

  final String message;

  @override
  String toString() => 'AuthException: $message';
}
