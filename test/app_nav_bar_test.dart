import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/features/home/presentation/widgets/app_nav_bar.dart';
import 'package:frontend/features/progress/data/progress_service.dart';
import 'package:frontend/providers/auth_provider.dart';
import 'package:frontend/providers/game_provider.dart';
import 'package:frontend/providers/progress_provider.dart';
import 'package:frontend/screens/home/home_screen.dart';
import 'package:frontend/services/game_service.dart';
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import 'helpers/test_support.dart';

int _selectedTab(WidgetTester tester) =>
    tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;

/// Taps a tab by its label on the bottom bar.
Future<void> _tapTab(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(of: find.byType(AppNavBar), matching: find.text(label)),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the bottom bar shows the four tabs and reports taps', (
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

    for (final label in ['Home', 'Level', 'Ranking', 'Profile']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(_selectedTab(tester), 0);

    await _tapTab(tester, 'Ranking');

    expect(selected, 2);
    expect(_selectedTab(tester), 2);
  });

  testWidgets('Home switches between its tabs from the bottom bar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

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
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(_selectedTab(tester), 0);
    expect(find.text('Your journey'), findsOneWidget);

    await _tapTab(tester, 'Profile');
    expect(_selectedTab(tester), 3);
    expect(find.text('Your progress'), findsOneWidget);
    expect(find.text('Rank #2 of 5'), findsOneWidget);

    await _tapTab(tester, 'Ranking');
    expect(_selectedTab(tester), 2);
    expect(find.text('Leaderboard'), findsOneWidget);

    await _tapTab(tester, 'Home');
    expect(_selectedTab(tester), 0);
    expect(find.text('Your journey'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
