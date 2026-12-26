import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/features/home/presentation/home_text.dart';
import 'package:frontend/features/home/presentation/widgets/app_nav_bar.dart';
import 'package:frontend/features/progress/data/progress_service.dart';
import 'package:frontend/providers/auth_provider.dart';
import 'package:frontend/providers/game_provider.dart';
import 'package:frontend/providers/progress_provider.dart';
import 'package:frontend/features/levels/domain/game_level.dart';
import 'package:frontend/features/levels/presentation/levels_screen.dart';
import 'package:frontend/screens/home/home_page.dart';
import 'package:frontend/screens/profile/profile_screen.dart';
import 'package:frontend/services/game_service.dart';
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import 'helpers/test_support.dart';

int _selectedTab(WidgetTester tester) =>
    tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;

/// Taps a tab by its label on the bottom bar.
Future<void> _tapTab(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(
      of: find.byType(AppNavBar),
      matching: find.byTooltip(label),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the bottom bar shows the three tabs and reports taps', (
    tester,
  ) async {
    var selected = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => Scaffold(
            bottomNavigationBar: AppNavBar(
              currentIndex: selected,
              onSelect: (index) => setState(() => selected = index),
            ),
          ),
        ),
      ),
    );

    for (final label in ['Home', 'Level', 'Profile']) {
      expect(find.byTooltip(label), findsOneWidget);
    }
    expect(_selectedTab(tester), 0);

    await _tapTab(tester, 'Profile');

    expect(selected, 2);
    expect(_selectedTab(tester), 2);
  });

  testWidgets('each tab opens its own page from the bottom bar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    reduceMotion(tester);

    final client = MockClient(serveSampleApi);
    final interceptor = MemoryInterceptor();
    final auth = await signedInAuth(userId: 6, username: 'dara');

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
          ChangeNotifierProvider<GameProvider>(
            create: (_) => GameProvider(
              gameService: GameService(
                client: client,
                interceptor: interceptor,
              ),
            ),
          ),
          ChangeNotifierProvider<ProgressProvider>(
            create: (_) => ProgressProvider(
              progressService: ProgressService(
                client: client,
                interceptor: interceptor,
              ),
              gameService: GameService(
                client: client,
                interceptor: interceptor,
              ),
            ),
          ),
        ],
        child: MaterialApp(
          initialRoute: '/home',
          routes: {
            '/home': (_) => const HomePage(),
            '/levels': (_) => LevelsScreen(
              levelLoader: () async => const [
                GameLevel(
                  id: 1,
                  title: 'Level 1',
                  difficulty: 'Easy',
                  pieceCount: 12,
                ),
              ],
            ),
            '/profile': (_) => const ProfileScreen(),
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(_selectedTab(tester), 0);
    expect(find.text(HomeText.yourJourney), findsOneWidget);

    await _tapTab(tester, 'Level');
    expect(_selectedTab(tester), 1);
    expect(find.text('Pick a difficulty to start playing'), findsOneWidget);

    await _tapTab(tester, 'Profile');
    expect(_selectedTab(tester), 2);
    expect(find.text('Your progress'), findsOneWidget);
    expect(find.text('Rank #2 of 5'), findsOneWidget);

    await _tapTab(tester, 'Home');
    expect(_selectedTab(tester), 0);
    expect(find.text(HomeText.yourJourney), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
