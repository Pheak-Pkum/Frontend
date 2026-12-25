import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/network/auth_interceptor.dart';
import 'package:frontend/providers/auth_provider.dart';
import 'package:frontend/services/auth_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Keeps tokens in memory instead of the platform's secure storage.
class MemoryInterceptor extends AuthInterceptor {
  MemoryInterceptor({this.token = 'access-token', this.refreshToken});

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

http.Response jsonResponse(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

/// An [AuthProvider] that has really signed in (against a fake server), so
/// widgets see `isAuthenticated == true` and a user with [userId].
Future<AuthProvider> signedInAuth({
  int userId = 7,
  String username = 'dara',
}) async {
  final client = MockClient(
    (request) async => jsonResponse({
      'access_token': 'access-token',
      'refresh_token': 'refresh-token',
      'user': {'id': userId, 'username': username, 'email': '$username@x.com'},
    }),
  );
  final auth = AuthProvider(
    authService: AuthService(client: client, interceptor: MemoryInterceptor()),
  );
  expectSignedIn(await auth.login(username, 'secret1'));
  return auth;
}

void expectSignedIn(bool success) {
  if (!success) throw StateError('test sign-in failed');
}

/// Sample rows shaped like `GET /users/progress`.
List<Map<String, dynamic>> sampleProgressJson() => [
  {
    'level_id': 1,
    'title': 'Level 1: Family & People',
    'difficulty': 'Easy',
    'target_score': 600,
    'best_score': 820,
    'best_stars': 3,
    'attempts': 2,
    'is_completed': true,
    'is_unlocked': true,
  },
  {
    'level_id': 2,
    'title': 'Level 2: Animals',
    'difficulty': 'Easy',
    'target_score': 700,
    'best_score': 300,
    'best_stars': 1,
    'attempts': 1,
    'is_completed': false,
    'is_unlocked': true,
  },
  {
    'level_id': 3,
    'title': 'Level 3: Daily Life',
    'difficulty': 'Medium',
    'target_score': 800,
    'best_score': 0,
    'best_stars': 0,
    'attempts': 0,
    'is_completed': false,
    'is_unlocked': false,
  },
];

/// Sample rows shaped like `GET /leaderboard`.
List<Map<String, dynamic>> sampleLeaderboardJson() => [
  for (final (i, name) in [
    'sokha',
    'dara',
    'bopha',
    'vireak',
    'chantha',
  ].indexed)
    {
      'rank': i + 1,
      'user_id': i + 5,
      'username': name,
      'score': 2400 - i * 350,
      'level': 6 - i,
      'xp': 1600 - i * 280,
      'avatar_url': null,
    },
];

/// Sample rows shaped like `GET /levels`.
List<Map<String, dynamic>> sampleLevelsJson() => [
  {
    'id': 1,
    'title': 'Level 1: Family & People (គ្រួសារ)',
    'difficulty': 'Easy',
    'piece_count': 12,
    'time_limit_seconds': 60,
  },
  {
    'id': 2,
    'title': 'Level 2: Animals (សត្វ)',
    'difficulty': 'Easy',
    'piece_count': 14,
    'time_limit_seconds': 60,
  },
  {
    'id': 3,
    'title': 'Level 3: Daily Life (ជីវភាពប្រចាំថ្ងៃ)',
    'difficulty': 'Medium',
    'piece_count': 16,
    'time_limit_seconds': 90,
  },
];

/// A fake server for screens that load levels, stats, progress and the
/// leaderboard. The signed-in player is "dara" (user 6): 450 XP, 5 games,
/// and 2nd of 5 players.
Future<http.Response> serveSampleApi(http.Request request) async {
  final path = request.url.path;
  if (path.endsWith('/levels')) return jsonResponse(sampleLevelsJson());
  if (path.endsWith('/users/stats')) {
    return jsonResponse({
      'games_played': 5,
      'games_won': 3,
      'total_score': 1900,
      'best_score': 820,
      'total_xp': 450,
    });
  }
  if (path.endsWith('/users/progress')) {
    return jsonResponse(sampleProgressJson());
  }
  if (path.endsWith('/leaderboard/me')) {
    return jsonResponse({'rank': 2, 'score': 2050, 'total_players': 5});
  }
  if (path.endsWith('/leaderboard')) {
    return jsonResponse(sampleLeaderboardJson());
  }
  return jsonResponse({'detail': 'Not found'}, 404);
}

/// Asks for reduced motion, as a player can in the system settings. Home's
/// decorative animations then stand still, so `pumpAndSettle` can finish.
void reduceMotion(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}
