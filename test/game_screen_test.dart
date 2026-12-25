import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/features/game/presentation/game_screen.dart';
import 'package:frontend/features/game/presentation/widgets/continue_dialog.dart';
import 'package:frontend/features/game/presentation/widgets/game_popup.dart';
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
    // "សង" is a real Khmer word that is not in the level.
    if (request.url.path.endsWith('/dictionary/check')) {
      return http.Response(
        jsonEncode({'exists': request.url.queryParameters['word'] == 'សង'}),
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
    Future<void> openBoard(
      WidgetTester tester, {
      List<Map<String, Object>>? tiles,
      ResultSaver? onResult,
      Size size = const Size(320, 568), // a small phone
    }) async {
      tester.view.physicalSize = size * 2;
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: GameScreen(
            onResult: onResult,
            level: const GameLevel(
              id: 1,
              title: 'Level 1',
              difficulty: 'Easy',
              pieceCount: 4,
            ),
            gameService: _singlePairApi(
              pieceCount: 4,
              tiles:
                  tiles ??
                  [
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

    testWidgets('a matched word pops up over the board, then goes away', (
      tester,
    ) async {
      await openBoard(tester);

      await tester.tap(find.text('ម'));
      await tester.pump();
      await tester.tap(find.text('ក'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));

      expect(find.byType(SnackBar), findsNothing);
      final popup = find.byType(GamePopup);
      expect(popup, findsOneWidget);
      expect(
        find.descendant(of: popup, matching: find.text('to come')),
        findsOneWidget,
      );
      expect(find.text('+100'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // The board stays playable underneath: no dialog, no blocked taps.
      await tester.tap(find.text('ស'), warnIfMissed: false);
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      expect(find.text('+100'), findsNothing);
      // "ស" and "ង" spell nothing here, so the player is told to undo.
      expect(find.text('No words left — tap Undo!'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(popup, findsNothing);
      final scale = tester.widget<AnimatedScale>(
        find.ancestor(of: find.text('ស'), matching: find.byType(AnimatedScale)),
      );
      expect(scale.scale, greaterThan(1)); // the tap selected the tile
    });

    testWidgets('a real word from outside the level pops up without points', (
      tester,
    ) async {
      await openBoard(tester);

      await tester.tap(find.text('ស'));
      await tester.pump();
      await tester.tap(find.text('ង'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));

      expect(find.byType(SnackBar), findsNothing);
      expect(find.text('សង'), findsOneWidget);
      expect(find.textContaining('not in this level'), findsOneWidget);
      expect(find.text('+100'), findsNothing);
      expect(find.text('0'), findsOneWidget); // score pill
      expect(tester.takeException(), isNull);
    });

    testWidgets('the speaker and an empty hint use the popup too', (
      tester,
    ) async {
      await openBoard(tester);
      await tester.tap(find.text('ម'));
      await tester.pump();
      await tester.tap(find.text('ក'));
      await tester.pumpAndSettle();
      final popup = find.byType(GamePopup);
      expect(popup, findsNothing);

      await tester.tap(find.byIcon(Icons.volume_up_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      expect(
        find.descendant(of: popup, matching: find.text('to come')),
        findsOneWidget,
      );
      expect(find.text('+100'), findsNothing);

      // Only "ស" and "ង" are left. A new message replaces the old one.
      await tester.tap(find.text('ជំនួយ'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      expect(popup, findsOneWidget);
      expect(find.text('No words left — tap Undo!'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a wrong pair pops up, and the last life ends the game', (
      tester,
    ) async {
      await openBoard(tester);
      final popup = find.byType(GamePopup);

      Future<void> wrongPair() async {
        await tester.tap(find.text('ម'));
        await tester.pump();
        await tester.tap(find.text('ស'));
        await tester.pump();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 1200));
      }

      for (final livesLeft in [2, 1]) {
        await wrongPair();
        for (final text in ['មិនត្រឹមត្រូវ!', 'ម', 'ស']) {
          expect(
            find.descendant(of: popup, matching: find.text(text)),
            findsOneWidget,
          );
        }
        expect(
          find.descendant(
            of: popup,
            matching: find.byIcon(Icons.favorite_rounded),
          ),
          findsNWidgets(livesLeft),
        );
        expect(find.byIcon(Icons.heart_broken_rounded), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpAndSettle();
        expect(popup, findsNothing);
      }

      await wrongPair();
      expect(popup, findsNothing);
      expect(find.text('Out of Lives!'), findsOneWidget);
    });

    testWidgets('the same tiles tapped the wrong way round are not a word', (
      tester,
    ) async {
      await openBoard(tester);

      await tester.tap(find.text('ក'));
      await tester.pump();
      await tester.tap(find.text('ម')); // "កម", not "មក"
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1200));

      expect(find.text('មិនត្រឹមត្រូវ!'), findsOneWidget);
      expect(find.text('+100'), findsNothing);
      expect(find.text('0'), findsOneWidget); // score pill
      await tester.pumpAndSettle();
      expect(find.text('ម'), findsOneWidget); // both tiles are still there
      expect(find.text('ក'), findsOneWidget);
    });

    testWidgets('a hint numbers the tiles in the order that spells the word', (
      tester,
    ) async {
      await openBoard(
        tester,
        tiles: [
          {'char': 'ក', 'is_dependent': false},
          {'char': 'ស', 'is_dependent': false},
          {'char': 'ម', 'is_dependent': false},
          {'char': 'ង', 'is_dependent': false},
        ],
      );
      await tester.tap(find.text('ជំនួយ'));
      await tester.pumpAndSettle();

      Finder numberOn(String letter, String number) => find.descendant(
        of: find.ancestor(
          of: find.text(letter),
          matching: find.byType(AnimatedScale),
        ),
        matching: find.text(number),
      );
      expect(numberOn('ម', '1'), findsOneWidget);
      expect(numberOn('ក', '2'), findsOneWidget);
    });

    testWidgets('a vowel sign tapped first still goes after its letter', (
      tester,
    ) async {
      await openBoard(
        tester,
        tiles: [
          {'char': 'ម', 'is_dependent': false},
          {'char': 'ក', 'is_dependent': true}, // stands in for a sign
          {'char': 'ស', 'is_dependent': false},
          {'char': 'ង', 'is_dependent': false},
        ],
      );
      await tester.tap(find.text('◌ក'));
      await tester.pump();
      await tester.tap(find.text('ម'));
      await tester.pump();

      expect(find.text('+100'), findsOneWidget);
    });

    testWidgets('two identical tiles are not a word', (tester) async {
      await openBoard(
        tester,
        tiles: [
          {'char': 'ង', 'is_dependent': false},
          {'char': 'ង', 'is_dependent': false},
          {'char': 'ម', 'is_dependent': false},
          {'char': 'ក', 'is_dependent': false},
        ],
      );
      await tester.tap(find.text('ង').first);
      await tester.pump();
      await tester.tap(find.text('ង').last);
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1200));

      expect(find.text('មិនត្រឹមត្រូវ!'), findsOneWidget);
      expect(find.text('0'), findsOneWidget); // score pill
      await tester.pumpAndSettle();
      expect(find.text('ង'), findsNWidgets(2)); // both tiles are still there
    });

    group('continuing a lost game', () {
      const phone = Size(390, 844); // tall enough for two rows of tiles
      const wordTiles = [
        {'char': 'ម', 'is_dependent': false},
        {'char': 'ក', 'is_dependent': false},
        {'char': 'ម', 'is_dependent': false},
        {'char': 'ក', 'is_dependent': false},
        {'char': 'ម', 'is_dependent': false},
        {'char': 'ក', 'is_dependent': false},
        {'char': 'ស', 'is_dependent': false},
        {'char': 'ង', 'is_dependent': false},
      ];

      Future<void> match(WidgetTester tester) async {
        await tester.tap(find.text('ម').first);
        await tester.pump();
        await tester.tap(find.text('ក').first);
        await tester.pumpAndSettle();
      }

      Future<void> mistake(WidgetTester tester) async {
        await tester.tap(find.text('ស').first);
        await tester.pump();
        await tester.tap(find.text('ម').first);
        await tester.pumpAndSettle();
      }

      Future<List<GameResult>> loseAllLives(
        WidgetTester tester, {
        int words = 2,
      }) async {
        final saved = <GameResult>[];
        await openBoard(
          tester,
          tiles: wordTiles,
          size: phone,
          onResult: (result) async {
            saved.add(result);
            return {'xp_earned': 0};
          },
        );
        for (var i = 0; i < words; i++) {
          await match(tester);
        }
        for (var i = 0; i < 3; i++) {
          await mistake(tester);
        }
        return saved;
      }

      testWidgets('gives one heart back and saves once, at the end', (
        tester,
      ) async {
        final saved = await loseAllLives(tester);
        expect(find.byType(ContinueDialog), findsOneWidget);
        expect(find.text('+1'), findsOneWidget);
        expect(find.text('Seconds'), findsNothing); // enough time is left
        expect(
          find.bySemanticsLabel('Continue for 100 points'),
          findsOneWidget,
        );
        expect(find.text('Level Completed!'), findsNothing);
        expect(saved, isEmpty);
        expect(tester.takeException(), isNull);

        await tester.tap(find.textContaining('Continue'));
        await tester.pumpAndSettle();
        expect(find.byType(ContinueDialog), findsNothing);
        expect(find.byIcon(Icons.favorite_rounded), findsOneWidget);
        expect(find.text('100'), findsOneWidget); // 200 minus the price
        expect(saved, isEmpty);

        // Losing again ends the game: only one continue.
        await mistake(tester);
        expect(find.byType(ContinueDialog), findsNothing);
        expect(find.text('Out of Lives!'), findsOneWidget);
        expect(saved, hasLength(1));
        expect(saved.single.score, 100);
        expect(saved.single.isCompleted, isFalse);
      });

      testWidgets('the popup fits every screen without scrolling', (
        tester,
      ) async {
        addTearDown(tester.view.reset);
        for (final size in const [
          Size(320, 568),
          Size(360, 640),
          Size(390, 844),
          Size(844, 390),
        ]) {
          for (final outOfLives in [true, false]) {
            for (final textScale in [1.0, 2.0]) {
              final where = '$size, lives: $outOfLives, text x$textScale';
              tester.view.physicalSize = size;
              tester.view.devicePixelRatio = 1;
              await tester.pumpWidget(const SizedBox.shrink());
              await tester.pumpWidget(
                MaterialApp(
                  builder: (context, child) => MediaQuery(
                    data: MediaQuery.of(context)
                        .copyWith(textScaler: TextScaler.linear(textScale)),
                    child: child!,
                  ),
                  home: ContinueDialog(
                    outOfLives: outOfLives,
                    extraSeconds: 18,
                    cost: 100,
                    score: 1100,
                  ),
                ),
              );
              await tester.pump(const Duration(milliseconds: 600));
              await tester.pumpAndSettle();

              expect(
                find.text('+1'),
                outOfLives ? findsOneWidget : findsNothing,
              );
              expect(find.text('+18'), findsOneWidget);
              expect(
                find.text('Use 100 points to keep playing.'),
                findsOneWidget,
              );
              expect(find.text('1000'), findsOneWidget); // 1100 minus the price
              expect(
                find.bySemanticsLabel('Continue for 100 points'),
                findsOneWidget,
              );
              // The buttons are on the screen, not pushed off the bottom.
              final screen = (Offset.zero & size).inflate(0.5);
              for (final text in ['Continue', 'No, thanks']) {
                final box = tester.getRect(find.text(text));
                expect(
                  screen.contains(box.topLeft) &&
                      screen.contains(box.bottomRight),
                  isTrue,
                  reason: '"$text" on $where',
                );
              }
              expect(tester.takeException(), isNull, reason: where);
            }
          }
        }
      });

      testWidgets('"No, thanks" saves and shows the result as before', (
        tester,
      ) async {
        final saved = await loseAllLives(tester);
        await tester.tap(find.text('No, thanks'));
        await tester.pumpAndSettle();

        expect(find.text('Try Again'), findsOneWidget);
        expect(saved, hasLength(1));
        expect(saved.single.score, 200); // nothing was paid
      });

      testWidgets('is not offered without the points to pay', (tester) async {
        final saved = await loseAllLives(tester, words: 0);
        expect(find.byType(ContinueDialog), findsNothing);
        expect(find.text('Out of Lives!'), findsOneWidget);
        expect(saved, hasLength(1));
      });

      testWidgets('one word is enough, and undo gives no refund', (
        tester,
      ) async {
        await loseAllLives(tester, words: 1);
        await tester.tap(find.textContaining('Continue'));
        await tester.pumpAndSettle();
        expect(find.text('0'), findsOneWidget); // 100 minus the price

        await tester.tap(find.text('ត្រឡប់'));
        await tester.pumpAndSettle();
        await match(tester);
        expect(find.text('0'), findsOneWidget); // same word, still paid for
        await match(tester);
        expect(find.text('100'), findsOneWidget);
      });

      testWidgets('gives time when the clock ran out, and at most 1 star', (
        tester,
      ) async {
        final saved = <GameResult>[];
        await openBoard(
          tester,
          tiles: wordTiles.sublist(0, 6),
          size: phone,
          onResult: (result) async {
            saved.add(result);
            return {'xp_earned': 0};
          },
        );
        await match(tester);
        await match(tester);
        for (var i = 0; i < 61; i++) {
          await tester.pump(const Duration(seconds: 1));
        }
        await tester.pumpAndSettle();
        expect(find.text('+20'), findsOneWidget);
        expect(find.text('Heart'), findsNothing);

        await tester.tap(find.textContaining('Continue'));
        await tester.pump();
        expect(find.byIcon(Icons.favorite_rounded), findsNWidgets(3));
        await tester.pumpAndSettle();
        await match(tester);

        expect(find.text('Level Completed!'), findsOneWidget);
        expect(saved, hasLength(1));
        expect(saved.single.isCompleted, isTrue);
        expect(saved.single.starsEarned, 1);
        expect(saved.single.timeSpentSeconds, 60);
      });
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
