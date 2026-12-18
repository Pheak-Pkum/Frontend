import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/features/game/presentation/game_screen.dart';
import 'package:frontend/features/home/presentation/home_dashboard.dart';
import 'package:frontend/features/home/presentation/widgets/home_stats_row.dart';
import 'package:frontend/features/levels/domain/game_level.dart';
import 'package:frontend/features/progress/data/progress_service.dart';
import 'package:frontend/features/progress/presentation/widgets/player_avatar.dart';
import 'package:frontend/providers/auth_provider.dart';
import 'package:frontend/providers/game_provider.dart';
import 'package:frontend/providers/progress_provider.dart';
import 'package:frontend/services/game_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import 'helpers/test_support.dart';

const _dog = WordEntry(
  id: 'w1',
  word: 'ឆ្កែ',
  romanization: 'chhkae',
  meaningKm: 'សត្វចិញ្ចឹម',
  meaningEn: 'dog',
  gradeLevel: 1,
);

/// Pumps Home on a phone-sized screen, with the data the Home page loads first.
/// Returns the tabs the page asked to open, in order.
Future<List<String>> _pumpHome(
  WidgetTester tester, {
  AuthProvider? auth,
  WordsLoader? wordsLoader,
}) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  final client = MockClient(serveSampleApi);
  final interceptor = MemoryInterceptor();
  final game = GameProvider(
    gameService: GameService(client: client, interceptor: interceptor),
  );
  final progress = ProgressProvider(
    progressService: ProgressService(client: client, interceptor: interceptor),
    gameService: GameService(client: client, interceptor: interceptor),
  );
  final player = auth ?? AuthProvider();
  await game.loadLevels();
  if (player.isAuthenticated) {
    await game.loadStats();
    await progress.loadProgress();
  }

  final opened = <String>[];
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: player),
        ChangeNotifierProvider<GameProvider>.value(value: game),
        ChangeNotifierProvider<ProgressProvider>.value(value: progress),
      ],
      child: MaterialApp(
        routes: {'/login': (_) => const Scaffold(body: Text('Login page'))},
        home: Scaffold(
          body: HomeDashboard(
            onOpenLevels: () => opened.add('levels'),
            onOpenRanking: () => opened.add('ranking'),
            onOpenProfile: () => opened.add('profile'),
            wordsLoader: wordsLoader ?? () async => const [_dog],
            clock: () => DateTime(2026, 12, 16, 9, 30),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return opened;
}

void main() {
  testWidgets(
    'a signed-in player sees their tier, stats, next level and rank',
    (tester) async {
      // user_id 6 is "dara", 2nd on the sample board.
      final auth = await signedInAuth(userId: 6, username: 'dara');
      await _pumpHome(tester, auth: auth);

      expect(find.text('dara'), findsOneWidget);
      expect(find.text('សួស្តី · Good morning'), findsOneWidget);
      expect(find.text('Learner'), findsOneWidget);
      expect(find.text('450 XP'), findsOneWidget);
      expect(find.text('150 XP to Scholar'), findsOneWidget);

      Finder stat(String text) => find.descendant(
        of: find.byType(HomeStatsRow),
        matching: find.text(text),
      );
      expect(stat('5'), findsOneWidget);
      expect(stat('820'), findsOneWidget);
      expect(stat('4 / 9'), findsOneWidget);

      // Level 1 is cleared, so Level 2 is up next.
      expect(find.text('UP NEXT · LEVEL 2'), findsOneWidget);
      expect(find.text('Your journey'), findsOneWidget);

      expect(find.text('#2'), findsOneWidget);
      expect(find.text("You're #2 of 5 players"), findsOneWidget);
      expect(find.text('2,050 pts · 351 pts to pass sokha'), findsOneWidget);

      expect(find.text('WORD OF THE DAY'), findsOneWidget);
      expect(find.text('chhkae'), findsOneWidget);
      expect(find.text('dog'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('a guest is invited to sign in and starts at level 1', (
    tester,
  ) async {
    await _pumpHome(tester);

    expect(find.text('Welcome, Guest'), findsOneWidget);
    expect(find.text('Games played'), findsNothing);
    expect(find.text('START · LEVEL 1'), findsOneWidget);
    expect(find.text("See who's on top"), findsOneWidget);

    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Login page'), findsOneWidget);
  });

  testWidgets('a locked level says which level unlocks it', (tester) async {
    final auth = await signedInAuth(userId: 6, username: 'dara');
    await _pumpHome(tester, auth: auth);

    final locked = find.text('Daily Life');
    await tester.ensureVisible(locked);
    await tester.pumpAndSettle();
    await tester.tap(locked);
    await tester.pump();

    expect(find.text('Complete Level 2 first to unlock!'), findsOneWidget);
    expect(find.byType(GameScreen), findsNothing);
  });

  testWidgets('the next level card opens that level in the game', (
    tester,
  ) async {
    final auth = await signedInAuth(userId: 6, username: 'dara');
    await _pumpHome(tester, auth: auth);

    await tester.tap(find.text('UP NEXT · LEVEL 2'));
    await tester.pumpAndSettle();

    final screen = tester.widget<GameScreen>(find.byType(GameScreen));
    expect(screen.level.id, 2);
    expect(screen.hasNextLevel, isTrue);
  });

  testWidgets('shortcuts open the Level, Ranking and Profile tabs', (
    tester,
  ) async {
    final auth = await signedInAuth(userId: 6, username: 'dara');
    final opened = await _pumpHome(tester, auth: auth);

    await tester.tap(find.text('See all'));
    await tester.tap(find.text('#2'));
    await tester.tap(find.byType(PlayerAvatar));
    final rankCard = find.text("You're #2 of 5 players");
    await tester.ensureVisible(rankCard);
    await tester.pumpAndSettle();
    await tester.tap(rankCard);

    expect(opened, ['levels', 'ranking', 'profile', 'ranking']);
  });

  testWidgets('the word of the day stays hidden when the dictionary fails', (
    tester,
  ) async {
    await _pumpHome(
      tester,
      wordsLoader: () async => throw http.ClientException('offline'),
    );

    expect(find.text('WORD OF THE DAY'), findsNothing);
    expect(find.text('START · LEVEL 1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
