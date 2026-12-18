import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/features/progress/data/progress_service.dart';
import 'package:frontend/features/progress/presentation/widgets/player_progress_card.dart';
import 'package:frontend/features/progress/presentation/widgets/stat_tile.dart';
import 'package:frontend/providers/auth_provider.dart';
import 'package:frontend/providers/game_provider.dart';
import 'package:frontend/providers/progress_provider.dart';
import 'package:frontend/screens/profile/profile_screen.dart';
import 'package:frontend/services/game_service.dart';
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import 'helpers/test_support.dart';

/// Pumps Profile on a phone-sized screen, with the data Home loads first.
Future<void> _pumpProfile(WidgetTester tester, {AuthProvider? auth}) async {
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
  if (player.isAuthenticated) {
    await game.loadStats();
    await progress.loadProgress();
    await progress.loadLeaderboard(signedIn: true);
  }

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: player),
        ChangeNotifierProvider<GameProvider>.value(value: game),
        ChangeNotifierProvider<ProgressProvider>.value(value: progress),
      ],
      child: MaterialApp(
        routes: {'/login': (_) => const Scaffold(body: Text('Login page'))},
        home: const ProfileScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a signed-in player sees their tier, rank, stats and progress', (
    tester,
  ) async {
    // user_id 6 is "dara", 2nd on the sample board.
    final auth = await signedInAuth(userId: 6, username: 'dara');
    await _pumpProfile(tester, auth: auth);

    // The page title (the footer tab has the same label).
    expect(
      find.descendant(
        of: find.byType(ListView),
        matching: find.text('Profile'),
      ),
      findsOneWidget,
    );
    expect(find.text('dara'), findsOneWidget);
    expect(find.text('dara@x.com'), findsOneWidget);
    // Once on the header, once on the progress card.
    expect(find.text('Learner'), findsNWidgets(2));
    expect(find.text('Rank #2 of 5'), findsOneWidget);

    Finder stat(String label, String value) => find.descendant(
      of: find.widgetWithText(StatTile, label),
      matching: find.text(value),
    );
    expect(stat('Games played', '5'), findsOneWidget);
    expect(stat('Total XP', '450'), findsOneWidget);
    expect(stat('Total score', '1,900'), findsOneWidget);

    Finder card(String text) => find.descendant(
      of: find.byType(PlayerProgressCard),
      matching: find.text(text),
    );
    expect(find.text('Your progress'), findsOneWidget);
    expect(card('450 XP'), findsOneWidget);
    expect(card('150 XP to Scholar'), findsOneWidget);
    // 4 of 9 stars over three levels, one level cleared.
    expect(card('4 / 9'), findsOneWidget);
    expect(card('1 / 3'), findsOneWidget);

    expect(find.text('Log out'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('logging out signs the player out and opens the sign-in page', (
    tester,
  ) async {
    final auth = await signedInAuth(userId: 6, username: 'dara');
    await _pumpProfile(tester, auth: auth);

    final logOut = find.text('Log out');
    await tester.ensureVisible(logOut);
    await tester.pumpAndSettle();
    await tester.tap(logOut);
    await tester.pumpAndSettle();

    expect(auth.isAuthenticated, isFalse);
    expect(find.text('Login page'), findsOneWidget);
  });

  testWidgets('a guest is told what signing in gives and can sign in', (
    tester,
  ) async {
    await _pumpProfile(tester);

    expect(find.text('Playing as a guest'), findsOneWidget);
    expect(find.text('Why sign in?'), findsOneWidget);
    expect(find.byType(StatTile), findsNothing);
    expect(find.text('Log out'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Login page'), findsOneWidget);
  });
}
