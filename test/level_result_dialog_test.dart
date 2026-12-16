import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/features/progress/presentation/widgets/level_result_dialog.dart';

const _win = LevelResultData(
  isWin: true,
  levelTitle: 'Level 1: Family & People',
  pairsMatched: 6,
  totalPairs: 6,
  matchScore: 600,
  timeBonus: 245,
  targetScore: 600,
);

const _lose = LevelResultData(
  isWin: false,
  levelTitle: 'Level 2: Animals',
  pairsMatched: 3,
  totalPairs: 7,
  matchScore: 300,
  timeBonus: 0,
  targetScore: 700,
);

/// Opens the dialog from a button and records which action was chosen.
Future<ValueNotifier<LevelResultAction?>> _open(
  WidgetTester tester,
  LevelResultData data, {
  bool hasNextLevel = true,
  Future<Map<String, dynamic>?>? saved,

  // The "Saving…" spinner never stops animating, so such tests cannot settle.
  bool settle = true,
}) async {
  final chosen = ValueNotifier<LevelResultAction?>(null);
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () async {
                chosen.value = await showLevelResultDialog(
                  context,
                  data: data,
                  hasNextLevel: hasNextLevel,
                  saved: saved,
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump(const Duration(milliseconds: 400));
  }
  return chosen;
}

void main() {
  group('LevelResultData', () {
    test('adds the time bonus and compares it with the target', () {
      expect(_win.totalScore, 845);
      expect(_win.reachedTarget, isTrue);
      expect(_win.stars, 3);
      expect(_lose.totalScore, 300);
      expect(_lose.reachedTarget, isFalse);
      expect(_lose.stars, 0); // 3 of 7 pairs is under 50%
    });
  });

  testWidgets('a win shows the score breakdown and offers the next level', (
    tester,
  ) async {
    final chosen = await _open(tester, _win);

    expect(find.text('Level Completed!'), findsOneWidget);
    expect(find.text('Level 1: Family & People'), findsOneWidget);
    expect(find.text('Pairs matched'), findsOneWidget);
    expect(find.text('Match score'), findsOneWidget);
    expect(find.text('Time bonus'), findsOneWidget);
    expect(find.text('+245'), findsOneWidget);
    expect(find.text('Total score'), findsOneWidget);
    expect(find.text('845'), findsOneWidget);
    expect(find.text('Target reached'), findsOneWidget);

    await tester.tap(find.text('Next Level'));
    await tester.pumpAndSettle();

    expect(chosen.value, LevelResultAction.next);
    expect(find.text('Level Completed!'), findsNothing);
  });

  testWidgets('a win can go back to the level list', (tester) async {
    final chosen = await _open(tester, _win);

    await tester.tap(find.text('Back to Levels'));
    await tester.pumpAndSettle();

    expect(chosen.value, LevelResultAction.back);
  });

  testWidgets('on the last level there is only one way out', (tester) async {
    await _open(tester, _win, hasNextLevel: false);

    expect(find.text('Next Level'), findsNothing);
    expect(find.text('Back to Levels'), findsOneWidget);
  });

  testWidgets('running out of time offers a retry and no time bonus', (
    tester,
  ) async {
    final chosen = await _open(tester, _lose);

    expect(find.text("Time's Up!"), findsOneWidget);
    expect(find.text('Time bonus'), findsNothing);
    expect(find.text('400 to go'), findsOneWidget);
    expect(find.text('Target reached'), findsNothing);

    await tester.tap(find.text('Try Again'));
    await tester.pumpAndSettle();

    expect(chosen.value, LevelResultAction.retry);
  });

  testWidgets('the back button cannot dismiss the dialog', (tester) async {
    await _open(tester, _win);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('Level Completed!'), findsOneWidget);
  });

  group('save status', () {
    testWidgets('shows progress while saving, then what was earned', (
      tester,
    ) async {
      final saving = Completer<Map<String, dynamic>?>();
      await _open(tester, _win, saved: saving.future, settle: false);

      expect(find.text('Saving your progress…'), findsOneWidget);

      saving.complete({'xp_earned': 105, 'is_new_best': true});
      await tester.pumpAndSettle();

      expect(find.text('Saving your progress…'), findsNothing);
      expect(find.text('+105 XP saved'), findsOneWidget);
      expect(find.text('New best!'), findsOneWidget);
    });

    testWidgets('does not claim a new best when it is not one', (tester) async {
      await _open(
        tester,
        _win,
        saved: Future.value({'xp_earned': 60, 'is_new_best': false}),
      );

      expect(find.text('+60 XP saved'), findsOneWidget);
      expect(find.text('New best!'), findsNothing);
    });

    testWidgets('tells a guest the result was not saved', (tester) async {
      await _open(tester, _win, saved: Future.value(null));

      expect(
        find.text('Not saved · sign in to keep your scores'),
        findsOneWidget,
      );
    });

    testWidgets('shows nothing when saving is not applicable', (tester) async {
      await _open(tester, _win);

      expect(find.textContaining('Saving'), findsNothing);
      expect(find.textContaining('Not saved'), findsNothing);
      expect(find.textContaining('XP saved'), findsNothing);
    });
  });

  testWidgets('fits a small phone screen without overflow', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await _open(tester, _win, saved: Future.value({'xp_earned': 105}));

    expect(tester.takeException(), isNull);
    expect(find.text('Next Level'), findsOneWidget);
  });
}
