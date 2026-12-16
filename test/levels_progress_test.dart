import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/features/levels/domain/game_level.dart';
import 'package:frontend/features/levels/presentation/levels_screen.dart';
import 'package:frontend/features/progress/data/progress_service.dart';
import 'package:frontend/providers/auth_provider.dart';
import 'package:frontend/providers/game_provider.dart';
import 'package:frontend/providers/progress_provider.dart';
import 'package:frontend/services/game_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import 'helpers/test_support.dart';

Future<List<GameLevel>> _threeLevels() async => const [
  GameLevel(
    id: 1,
    title: 'Level 1: Family',
    difficulty: 'Easy',
    pieceCount: 12,
  ),
  GameLevel(
    id: 2,
    title: 'Level 2: Animals',
    difficulty: 'Easy',
    pieceCount: 14,
  ),
  GameLevel(
    id: 3,
    title: 'Level 3: Daily Life',
    difficulty: 'Medium',
    pieceCount: 16,
  ),
];

Future<void> _pump(
  WidgetTester tester, {
  required AuthProvider auth,
  Future<http.Response> Function(http.Request request)? progressHandler,
}) async {
  final client = MockClient(
    progressHandler ?? (request) async => jsonResponse(sampleProgressJson()),
  );
  final interceptor = MemoryInterceptor();
  final progress = ProgressProvider(
    progressService: ProgressService(client: client, interceptor: interceptor),
    gameService: GameService(client: client, interceptor: interceptor),
  );

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: auth),
        ChangeNotifierProvider<GameProvider>(create: (_) => GameProvider()),
        ChangeNotifierProvider<ProgressProvider>.value(value: progress),
      ],
      child: MaterialApp(home: LevelsScreen(levelLoader: _threeLevels)),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows stars and best score from the saved progress', (
    tester,
  ) async {
    await _pump(tester, auth: await signedInAuth());

    expect(find.text('Best 820'), findsOneWidget); // level 1
    expect(find.text('Best 300'), findsOneWidget); // level 2
    // Level 3 has never been played.
    expect(find.text('Level 3: Daily Life'), findsOneWidget);
    expect(find.textContaining('Best 0'), findsNothing);
  });

  testWidgets('opens the levels the server says are unlocked', (tester) async {
    await _pump(tester, auth: await signedInAuth());

    // Level 2 is unlocked by saved progress even though this session has
    // not cleared level 1: it shows its number, not a lock.
    expect(find.byIcon(Icons.check_rounded), findsOneWidget); // level 1 cleared
    expect(
      find.byIcon(Icons.lock_rounded),
      findsNWidgets(2),
    ); // L3 avatar + trailing
    expect(find.text('2'), findsOneWidget); // level 2 avatar

    await tester.tap(find.text('Level 3: Daily Life'));
    await tester.pump();

    expect(find.text('Complete Level 2 first to unlock!'), findsOneWidget);
  });

  testWidgets('a guest keeps the original behaviour: only level 1 is open', (
    tester,
  ) async {
    await _pump(tester, auth: AuthProvider());

    expect(find.textContaining('Best '), findsNothing);
    expect(find.byIcon(Icons.lock_rounded), findsNWidgets(4)); // levels 2 and 3
    expect(find.byIcon(Icons.check_rounded), findsNothing);
  });

  testWidgets('works when the progress request fails', (tester) async {
    await _pump(
      tester,
      auth: await signedInAuth(),
      progressHandler: (request) async => jsonResponse({'detail': 'boom'}, 500),
    );

    expect(find.text('Level 1: Family'), findsOneWidget);
    expect(find.textContaining('Best '), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
