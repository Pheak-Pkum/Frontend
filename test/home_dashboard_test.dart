import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/features/game/presentation/game_screen.dart';
import 'package:frontend/features/home/presentation/home_dashboard.dart';
import 'package:frontend/features/home/presentation/home_text.dart';
import 'package:frontend/features/home/presentation/widgets/home_stats_row.dart';
import 'package:frontend/features/progress/data/progress_service.dart';
import 'package:frontend/features/progress/presentation/widgets/player_avatar.dart';
import 'package:frontend/providers/auth_provider.dart';
import 'package:frontend/providers/game_provider.dart';
import 'package:frontend/providers/progress_provider.dart';
import 'package:frontend/services/game_service.dart';
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import 'helpers/test_support.dart';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

/// Pumps Home on a phone-sized screen, with the data the Home page loads first.
/// Returns the tabs the page asked to open, in order.
Future<List<String>> _pumpHome(
  WidgetTester tester, {
  AuthProvider? auth,
}) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  reduceMotion(tester);

  final client = MockClient(serveSampleApi);
  final interceptor = MemoryInterceptor();
  final player = auth ?? AuthProvider();
  final progressClient = player.isAuthenticated
      ? client
      : MockClient((request) async {
          if (request.url.path.contains('/progress')) {
            return http.Response('{"detail":"Not authenticated"}', 401);
          }
          return serveSampleApi(request);
        });

  final game = GameProvider(
    gameService: GameService(client: client, interceptor: interceptor),
  );
  final progress = ProgressProvider(
    progressService: ProgressService(
      client: progressClient,
      interceptor: interceptor,
    ),
    gameService: GameService(client: client, interceptor: interceptor),
  );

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
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });
  testWidgets(
    'a signed-in player sees their tier, stats, next level and rank',
    (tester) async {
      // user_id 6 is "dara", 2nd on the sample board.
      final auth = await signedInAuth(userId: 6, username: 'dara');
      await _pumpHome(tester, auth: auth);

      expect(find.text('Welcome back, dara'), findsNothing); // Khmer only
      expect(find.text('សូមស្វាគមន៍ dara'), findsOneWidget);
      expect(find.text('អរុណសួស្តី'), findsOneWidget);
      expect(find.text(HomeText.tier('Learner')), findsOneWidget);
      expect(find.text('Learner'), findsNothing);
      expect(find.text('450 XP'), findsOneWidget);
      expect(find.text(HomeText.xpToNext(150, 'Scholar')), findsOneWidget);

      Finder stat(String text) => find.descendant(
        of: find.byType(HomeStatsRow),
        matching: find.text(text),
      );
      expect(stat('5'), findsOneWidget);
      expect(stat('820'), findsOneWidget);
      expect(stat('4 / 9'), findsOneWidget);

      // Level 1 is cleared, so Level 2 is up next.
      expect(
        find.text('${HomeText.tag('UP NEXT')} · ${HomeText.level} 2'),
        findsOneWidget,
      );
      expect(find.text(HomeText.yourJourney), findsOneWidget);

      expect(find.text('#2'), findsOneWidget);
      expect(find.text(HomeText.yourPlace(2, 5)), findsOneWidget);
      expect(find.text(HomeText.points('2,050')), findsOneWidget);

      expect(find.text('WORD OF THE DAY'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('a guest is invited to sign in and starts at level 1', (
    tester,
  ) async {
    await _pumpHome(tester);

    expect(find.text('Welcome, Guest'), findsOneWidget);
    expect(find.text('Games played'), findsNothing);
    expect(
      find.text('${HomeText.tag('START')} · ${HomeText.level} 1'),
      findsOneWidget,
    );
    expect(find.text(HomeText.seeTop), findsOneWidget);

    // The hero button (the promo banner has a "Sign in" button too).
    await tester.tap(find.widgetWithText(FilledButton, 'ចូលគណនី').first);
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

    await tester.tap(
      find.text('${HomeText.tag('UP NEXT')} · ${HomeText.level} 2'),
    );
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

    await tester.tap(find.text('#2'));
    await tester.tap(find.byType(PlayerAvatar));
    final seeAll = find.text(HomeText.seeAll);
    await tester.ensureVisible(seeAll);
    await tester.pumpAndSettle();
    await tester.tap(seeAll);
    final rankCard = find.text(HomeText.yourPlace(2, 5));
    await tester.ensureVisible(rankCard);
    await tester.pumpAndSettle();
    await tester.tap(rankCard);

    expect(opened, ['ranking', 'profile', 'levels', 'ranking']);
  });
}
