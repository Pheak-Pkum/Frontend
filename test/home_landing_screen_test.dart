import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/features/progress/data/progress_service.dart';
import 'package:frontend/providers/auth_provider.dart';
import 'package:frontend/providers/game_provider.dart';
import 'package:frontend/providers/progress_provider.dart';
import 'package:frontend/screens/home/home_landing_screen.dart';
import 'package:frontend/services/game_service.dart';
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import 'helpers/test_support.dart';

void main() {
  testWidgets('landing page shows the design and fits a small phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(640, 1136); // 320 x 568 logical
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MaterialApp(home: HomeLandingScreen()));

    expect(find.text('ពាក្យផ្គុំ'), findsOneWidget);
    expect(find.text('សៀវ'), findsOneWidget);
    expect(find.text('ភៅ'), findsOneWidget);
    expect(find.text('PLAY'), findsOneWidget);
    expect(find.byTooltip('Home'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  Future<void> pumpLanding(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final client = MockClient(serveSampleApi);
    final interceptor = MemoryInterceptor();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AuthProvider()),
          ChangeNotifierProvider(
            create: (_) => GameProvider(
              gameService: GameService(
                client: client,
                interceptor: interceptor,
              ),
            ),
          ),
          ChangeNotifierProvider(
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
          home: const HomeLandingScreen(),
          routes: {
            '/home': (_) => const Scaffold(body: Text('home page')),
            '/levels': (_) => const Scaffold(body: Text('level page')),
            '/profile': (_) => const Scaffold(body: Text('profile page')),
          },
        ),
      ),
    );
  }

  testWidgets('a tab other than Home opens that page', (tester) async {
    await pumpLanding(tester);
    await tester.tap(find.byTooltip('Profile'));
    await tester.pumpAndSettle();

    expect(find.text('profile page'), findsOneWidget);
  });

  testWidgets('PLAY opens the Level page', (tester) async {
    await pumpLanding(tester);
    await tester.tap(find.text('PLAY'));
    await tester.pumpAndSettle();

    expect(find.text('level page'), findsOneWidget);
  });
}
