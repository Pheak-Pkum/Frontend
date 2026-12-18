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
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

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
  testWidgets('groups the levels into one card per difficulty', (tester) async {
    await _pump(tester, auth: AuthProvider());

    expect(find.text('ជ្រើសរើសកម្រិតលំបាក'), findsOneWidget);
    expect(find.text('Pick a difficulty to start playing'), findsOneWidget);
    expect(find.text('ងាយស្រួល'), findsOneWidget);
    expect(find.text('Easy'), findsOneWidget);
    expect(find.text('មធ្យម'), findsOneWidget);
    expect(find.text('Medium'), findsOneWidget);
    // The sample data has no Hard levels, so there is no Hard card.
    expect(find.text('លំបាក'), findsNothing);
  });

  testWidgets('shows the stars earned in each difficulty', (tester) async {
    final semantics = tester.ensureSemantics();
    await _pump(tester, auth: await signedInAuth());

    // Easy: level 1 has 3 stars, level 2 has 1 -> average 2.
    expect(find.bySemanticsLabel(RegExp('2 of 3 stars')), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('0 of 3 stars')),
      findsOneWidget,
    ); // Medium
    semantics.dispose();
  });

  testWidgets('a difficulty stays locked until its first level opens', (
    tester,
  ) async {
    await _pump(tester, auth: await signedInAuth());

    // Medium (level 3) is still locked: lock on its icon and its button.
    expect(find.byIcon(Icons.lock_rounded), findsNWidgets(2));

    await tester.tap(find.text('មធ្យម'));
    await tester.pump();

    expect(find.text('Complete Level 2 first to unlock!'), findsOneWidget);
  });

  testWidgets('a guest has only the first difficulty open', (tester) async {
    final semantics = tester.ensureSemantics();
    await _pump(tester, auth: AuthProvider());

    expect(find.bySemanticsLabel(RegExp('0 of 3 stars')), findsNWidgets(2));
    expect(find.byIcon(Icons.lock_rounded), findsNWidgets(2)); // Medium only
    expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget); // Easy
    semantics.dispose();
  });

  testWidgets('works when the progress request fails', (tester) async {
    await _pump(
      tester,
      auth: await signedInAuth(),
      progressHandler: (request) async => jsonResponse({'detail': 'boom'}, 500),
    );

    expect(find.text('ងាយស្រួល'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
