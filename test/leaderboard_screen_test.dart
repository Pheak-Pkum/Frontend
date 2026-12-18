import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/features/progress/data/progress_service.dart';
import 'package:frontend/features/progress/presentation/leaderboard_screen.dart';
import 'package:frontend/providers/auth_provider.dart';
import 'package:frontend/providers/progress_provider.dart';
import 'package:frontend/services/game_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import 'helpers/test_support.dart';

/// Pumps the leaderboard against a fake server that answers [handler].
Future<List<String>> _pumpBoard(
  WidgetTester tester, {
  required Future<http.Response> Function(http.Request request) handler,
  AuthProvider? auth,
}) async {
  final requested = <String>[];
  final client = MockClient((request) {
    requested.add(request.url.path);
    return handler(request);
  });
  final interceptor = MemoryInterceptor();
  final progress = ProgressProvider(
    progressService: ProgressService(client: client, interceptor: interceptor),
    gameService: GameService(client: client, interceptor: interceptor),
  );

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(
          value: auth ?? AuthProvider(),
        ),
        ChangeNotifierProvider<ProgressProvider>.value(value: progress),
      ],
      child: const MaterialApp(home: LeaderboardScreen()),
    ),
  );
  await tester.pumpAndSettle();
  return requested;
}

Future<http.Response> _serve(http.Request request) async {
  if (request.url.path.endsWith('/leaderboard/me')) {
    return jsonResponse({'rank': 2, 'score': 2050, 'total_players': 5});
  }
  return jsonResponse(sampleLeaderboardJson());
}

void main() {
  testWidgets('shows the podium and the rest of the ranking', (tester) async {
    await _pumpBoard(tester, handler: _serve);

    expect(find.text('Leaderboard'), findsOneWidget);
    // Podium: top three.
    expect(find.text('sokha'), findsOneWidget);
    expect(find.text('dara'), findsOneWidget);
    expect(find.text('bopha'), findsOneWidget);
    expect(find.text('2,400 pts'), findsOneWidget);
    // Rows for places 4 and 5.
    expect(find.text('vireak'), findsOneWidget);
    expect(find.text('chantha'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    expect(find.text('5'), findsOneWidget);
  });

  testWidgets('a guest sees a sign-in prompt and no personal rank', (
    tester,
  ) async {
    final requested = await _pumpBoard(tester, handler: _serve);

    expect(
      find.text('Sign in to save your scores and see your own rank.'),
      findsOneWidget,
    );
    expect(find.text('Your position'), findsNothing);
    expect(requested.any((path) => path.endsWith('/leaderboard/me')), isFalse);
  });

  testWidgets('a signed-in player is marked and sees their position', (
    tester,
  ) async {
    // user_id 6 is "dara" in the sample board.
    final auth = await signedInAuth(userId: 6, username: 'dara');

    await _pumpBoard(tester, handler: _serve, auth: auth);

    expect(find.text('dara (You)'), findsOneWidget);
    expect(find.text('Your position'), findsOneWidget);
    expect(find.text('#2'), findsOneWidget);
    expect(find.text('of 5 players'), findsOneWidget);
    // Shown on the podium (dara is 2nd) and again in the position bar.
    expect(find.text('2,050 pts'), findsNWidgets(2));
    expect(
      find.text('Sign in to save your scores and see your own rank.'),
      findsNothing,
    );
  });

  testWidgets('a signed-in player without a game yet has no position bar', (
    tester,
  ) async {
    final auth = await signedInAuth(userId: 99, username: 'newbie');

    await _pumpBoard(
      tester,
      auth: auth,
      handler: (request) async {
        if (request.url.path.endsWith('/leaderboard/me')) {
          return jsonResponse({'rank': null, 'score': 0, 'total_players': 5});
        }
        return jsonResponse(sampleLeaderboardJson());
      },
    );

    expect(find.text('Your position'), findsNothing);
    expect(find.text('sokha'), findsOneWidget);
  });

  testWidgets('shows a friendly message when nobody has played', (
    tester,
  ) async {
    await _pumpBoard(tester, handler: (request) async => jsonResponse([]));

    expect(find.text('No scores yet'), findsOneWidget);
    expect(
      find.text('Finish a level to be the first on the board.'),
      findsOneWidget,
    );
  });

  testWidgets('shows an error with a retry that recovers', (tester) async {
    var healthy = false;
    await _pumpBoard(
      tester,
      handler: (request) async {
        if (!healthy) return jsonResponse({'detail': 'boom'}, 500);
        return jsonResponse(sampleLeaderboardJson());
      },
    );

    expect(
      find.text('Could not load the leaderboard. Check your connection.'),
      findsOneWidget,
    );

    healthy = true;
    await tester.tap(find.text('Try Again'));
    await tester.pumpAndSettle();

    expect(find.text('sokha'), findsOneWidget);
    expect(find.text('Try Again'), findsNothing);
  });

  testWidgets('copes with a podium of one or two players', (tester) async {
    await _pumpBoard(
      tester,
      handler: (request) async =>
          jsonResponse(sampleLeaderboardJson().take(2).toList()),
    );

    expect(find.text('sokha'), findsOneWidget);
    expect(find.text('dara'), findsOneWidget);
    expect(find.text('bopha'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
