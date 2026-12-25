import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/features/game/presentation/game_screen.dart';
import 'package:frontend/features/levels/domain/game_level.dart';
import 'package:frontend/models/game_models.dart';
import 'package:frontend/services/game_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// One level with a single pair: tapping "ម" then "ក" spells the word "មក".
GameService _singlePairApi({
  int pieceCount = 2,
  List<Map<String, Object>>? tiles,
}) {
  final client = MockClient((request) async {
    final headers = {'content-type': 'application/json; charset=utf-8'};
    if (request.url.path.endsWith('/levels/words')) {
      return http.Response(
        jsonEncode([
          {
            'id': 'w_001',
            'word': 'មក',
            'romanization': 'mok',
            'meaning_km': 'មក',
            'meaning_en': 'to come',
            'grade_level': 1,
          },
        ]),
        200,
        headers: headers,
      );
    }
    if (request.url.path.endsWith('/levels/1')) {
      return http.Response(
        jsonEncode({
          'id': 1,
          'title': 'Level 1',
          'difficulty': 'Easy',
          'piece_count': pieceCount,
          'time_limit_seconds': 60,
          'grid_columns': 9,
          'max_add_rows': 1,
          'target_score': 100,
          'tiles':
              tiles ??
              [
                {'char': 'ម', 'is_dependent': false},
                {'char': 'ក', 'is_dependent': false},
              ],
        }),
        200,
        headers: headers,
      );
    }
    return http.Response('not found', 404);
  });
  return GameService(client: client);
}

Future<void> _playLevel(
  WidgetTester tester,
  ResultSaver? onResult, {
  bool hasNextLevel = false,
  void Function(Object? result)? onPopped,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () async {
                final result = await Navigator.of(context).push<String>(
                  MaterialPageRoute(
                    builder: (_) => GameScreen(
                      level: const GameLevel(
                        id: 1,
                        title: 'Level 1',
                        difficulty: 'Easy',
                        pieceCount: 2,
                      ),
                      hasNextLevel: hasNextLevel,
                      gameService: _singlePairApi(),
                      onResult: onResult,
                    ),
                  ),
                );
                onPopped?.call(result);
              },
              child: const Text('play'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('play'));
  await tester.pumpAndSettle();

  await tester.tap(find.text('ម'));
  await tester.pump();
  await tester.tap(find.text('ក'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('submits the finished game and shows what it earned', (
    tester,
  ) async {
    GameResult? submitted;

    await _playLevel(tester, (result) async {
      submitted = result;
      return {'stars_earned': 3, 'xp_earned': 105, 'is_new_best': true};
    });

    expect(find.text('Level Completed!'), findsOneWidget);
    expect(submitted, isNotNull);
    expect(submitted!.levelId, 1);
    expect(submitted!.isCompleted, isTrue);
    expect(submitted!.wordsMatched, 1);
    expect(submitted!.totalWords, 1);
    // 100 for the dictionary word plus a time bonus for the seconds left.
    expect(submitted!.score, greaterThan(100));
    expect(submitted!.isTargetReached, isTrue);
    expect(find.text('+105 XP saved'), findsOneWidget);
    expect(find.text('New best!'), findsOneWidget);
  });

  testWidgets('shows the score breakdown from the real game', (tester) async {
    await _playLevel(tester, null);

    expect(find.text('Level Completed!'), findsOneWidget);
    expect(find.text('Match score'), findsOneWidget);
    // One dictionary word (the score pill behind the dialog also reads 100).
    expect(
      find.descendant(of: find.byType(Dialog), matching: find.text('100')),
      findsOneWidget,
    );
    expect(find.text('Time bonus'), findsOneWidget);
    expect(find.text('Target reached'), findsOneWidget);
  });

  testWidgets('tells guests their progress was not saved', (tester) async {
    await _playLevel(tester, (result) async => null);

    expect(find.text('Level Completed!'), findsOneWidget);
    expect(
      find.text('Not saved · sign in to keep your scores'),
      findsOneWidget,
    );
  });

  testWidgets('plays without a saver and shows no save status', (tester) async {
    await _playLevel(tester, null);

    expect(find.text('Level Completed!'), findsOneWidget);
    expect(find.textContaining('Not saved'), findsNothing);
    expect(find.text('Saving your progress…'), findsNothing);
  });

  testWidgets('"Back to Levels" leaves the game with "completed"', (
    tester,
  ) async {
    Object? popped = 'unset';
    await _playLevel(tester, null, onPopped: (result) => popped = result);

    await tester.tap(find.text('Back to Levels'));
    await tester.pumpAndSettle();

    expect(popped, 'completed');
    expect(find.text('play'), findsOneWidget);
  });

  testWidgets('"Next Level" leaves the game with "next"', (tester) async {
    Object? popped = 'unset';
    await _playLevel(
      tester,
      null,
      hasNextLevel: true,
      onPopped: (result) => popped = result,
    );

    await tester.tap(find.text('Next Level'));
    await tester.pumpAndSettle();

    expect(popped, 'next');
  });

  group('game board', () {
    Future<void> openBoard(WidgetTester tester) async {
      tester.view.physicalSize = const Size(640, 1136); // a small phone
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: GameScreen(
            level: const GameLevel(
              id: 1,
              title: 'Level 1',
              difficulty: 'Easy',
              pieceCount: 4,
            ),
            gameService: _singlePairApi(
              pieceCount: 4,
              tiles: [
                {'char': 'ម', 'is_dependent': false},
                {'char': 'ក', 'is_dependent': false},
                {'char': 'ស', 'is_dependent': false},
                {'char': 'ង', 'is_dependent': false},
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('shows the matched-word card, level, score and actions', (
      tester,
    ) async {
      await openBoard(tester);

      // Before any match the card asks the player to pick two tiles.
      expect(find.text('ពាក្យដែលបានផ្គូផ្គង'), findsOneWidget);
      expect(find.text('ជ្រើសរើស ២ តួអក្សរដើម្បីផ្គូផ្គង'), findsOneWidget);
      expect(find.text('វគ្គ ១'), findsOneWidget);
      expect(find.text('ជំនួយ'), findsOneWidget);
      expect(find.text('ថែមជួរ'), findsOneWidget);
      expect(find.text('ត្រឡប់'), findsOneWidget);
      expect(find.byTooltip('Level'), findsOneWidget); // the footer tab
      expect(tester.takeException(), isNull);

      // After a match it shows the word and its meaning.
      await tester.tap(find.text('ម'));
      await tester.pump();
      await tester.tap(find.text('ក'));
      await tester.pump();
      expect(find.text('មក (mok)'), findsOneWidget);
      expect(find.text('មក — to come'), findsOneWidget);
      expect(find.text('ជ្រើសរើស ២ តួអក្សរដើម្បីផ្គូផ្គង'), findsNothing);
    });

    testWidgets('undo takes back the last match', (tester) async {
      await openBoard(tester);

      await tester.tap(find.text('ម'));
      await tester.pump();
      await tester.tap(find.text('ក'));
      await tester.pump();
      expect(find.text('100'), findsOneWidget); // score pill
      expect(find.text('ម'), findsNothing); // both tiles cleared

      await tester.tap(find.text('ត្រឡប់'));
      await tester.pump();

      expect(find.text('0'), findsOneWidget);
      expect(find.text('ម'), findsOneWidget);
      expect(find.text('ក'), findsOneWidget);
    });
  });
}
