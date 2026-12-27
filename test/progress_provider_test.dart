import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/features/progress/data/progress_service.dart';
import 'package:frontend/providers/progress_provider.dart';
import 'package:frontend/services/game_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'helpers/test_support.dart';

import 'package:shared_preferences/shared_preferences.dart';

/// A [ProgressProvider] talking to [handler] instead of a real server.
ProgressProvider _providerFor(
  Future<http.Response> Function(http.Request request) handler,
) {
  final client = MockClient(handler);
  final interceptor = MemoryInterceptor();
  return ProgressProvider(
    progressService: ProgressService(client: client, interceptor: interceptor),
    gameService: GameService(client: client, interceptor: interceptor),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });
  group('level progress', () {
    test(
      'summarises stars, cleared levels and the next level to play',
      () async {
        final provider = _providerFor(
          (request) async => jsonResponse(sampleProgressJson()),
        );

        await provider.loadProgress();

        expect(provider.levels, hasLength(3));
        expect(provider.totalStars, 4);
        expect(provider.maxStars, 9);
        expect(provider.completedCount, 1);
        expect(provider.progressFor(2)!.bestScore, 300);
        expect(provider.progressFor(99), isNull);
        // Level 1 is cleared and level 2 is open but not cleared.
        expect(provider.nextLevel!.levelId, 2);
      },
    );

    test('nextLevel is the last level once everything is cleared', () async {
      final cleared = [
        for (final level in sampleProgressJson())
          {...level, 'is_completed': true, 'is_unlocked': true},
      ];
      final provider = _providerFor((request) async => jsonResponse(cleared));

      await provider.loadProgress();

      expect(provider.nextLevel!.levelId, 3);
      expect(provider.nextLevel!.isCompleted, isTrue);
    });

    test('has no next level before anything is loaded', () {
      final provider = _providerFor((request) async => jsonResponse([]));

      expect(provider.nextLevel, isNull);
      expect(provider.totalStars, 0);
      expect(provider.maxStars, 0);
    });

    test('a guest (401 even after refresh) ends up with no progress', () async {
      final provider = _providerFor(
        (request) async =>
            jsonResponse({'detail': 'Authentication required'}, 401),
      );

      await provider.loadProgress();

      expect(provider.levels, isEmpty);
    });

    test('keeps the last progress when the server is unreachable', () async {
      var online = true;
      final provider = _providerFor((request) async {
        if (!online) return jsonResponse({'detail': 'boom'}, 500);
        return jsonResponse(sampleProgressJson());
      });
      await provider.loadProgress();

      online = false;
      await provider.loadProgress();

      expect(provider.levels, hasLength(3));
    });

    test('clear() forgets the previous player', () async {
      final provider = _providerFor(
        (request) async => jsonResponse(sampleProgressJson()),
      );
      await provider.loadProgress();

      provider.clear();

      expect(provider.levels, isEmpty);
      expect(provider.myRank, isNull);
    });
  });

  group('leaderboard', () {
    test('loads the board and my rank for a signed-in player', () async {
      final provider = _providerFor((request) async {
        if (request.url.path.endsWith('/leaderboard/me')) {
          return jsonResponse({'rank': 2, 'score': 2050, 'total_players': 5});
        }
        return jsonResponse(sampleLeaderboardJson());
      });

      await provider.loadLeaderboard(signedIn: true);

      expect(provider.hasLeaderboard, isTrue);
      expect(provider.leaderboard, hasLength(5));
      expect(provider.leaderboard.first.username, 'sokha');
      expect(provider.myRank!.rank, 2);
      expect(provider.leaderboardError, isNull);
      expect(provider.isLoadingLeaderboard, isFalse);
    });

    test('does not ask for a rank when nobody is signed in', () async {
      final paths = <String>[];
      final provider = _providerFor((request) async {
        paths.add(request.url.path);
        return jsonResponse(sampleLeaderboardJson());
      });

      await provider.loadLeaderboard(signedIn: false);

      expect(provider.leaderboard, hasLength(5));
      expect(provider.myRank, isNull);
      expect(paths.any((path) => path.endsWith('/leaderboard/me')), isFalse);
    });

    test('reports an error when the first load fails', () async {
      final provider = _providerFor(
        (request) async => jsonResponse({'detail': 'boom'}, 500),
      );

      await provider.loadLeaderboard(signedIn: false);

      expect(provider.hasLeaderboard, isFalse);
      expect(provider.leaderboardError, isNotNull);
    });

    test('keeps showing the last board when a refresh fails', () async {
      var online = true;
      final provider = _providerFor((request) async {
        if (!online) return jsonResponse({'detail': 'boom'}, 500);
        return jsonResponse(sampleLeaderboardJson());
      });
      await provider.loadLeaderboard(signedIn: false);

      online = false;
      await provider.loadLeaderboard(signedIn: false);

      expect(provider.hasLeaderboard, isTrue);
      expect(provider.leaderboard, hasLength(5));
      expect(provider.leaderboardError, isNotNull);
    });

    test('a missing rank does not break the board', () async {
      final provider = _providerFor((request) async {
        if (request.url.path.endsWith('/leaderboard/me')) {
          return jsonResponse({'detail': 'boom'}, 500);
        }
        return jsonResponse(sampleLeaderboardJson());
      });

      await provider.loadLeaderboard(signedIn: true);

      expect(provider.hasLeaderboard, isTrue);
      expect(provider.myRank, isNull);
    });
  });
}
