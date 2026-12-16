// TEMPORARY: renders screenshots for a visual review. Delete after use.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/theme/app_theme.dart';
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

const _shotKey = ValueKey('shot');
const _tabs = ['Home', 'Level', 'Ranking', 'Profile'];

Future<void> _loadFonts() async {
  Future<void> load(String family, List<String> paths) async {
    final loader = FontLoader(family);
    for (final path in paths) {
      final bytes = File(path).readAsBytesSync();
      loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    }
    await loader.load();
  }

  const m = 'D:/Download/Flutter/bin/cache/artifacts/material_fonts';
  await load('MaterialIcons', ['$m/materialicons-regular.otf']);
  await load('Roboto', [
    '$m/roboto-regular.ttf',
    '$m/roboto-medium.ttf',
    '$m/roboto-bold.ttf',
    '$m/roboto-black.ttf',
  ]);
  await load('Noto Sans Khmer', [
    'C:/Windows/Fonts/LeelawUI.ttf',
    'C:/Windows/Fonts/LeelaUIb.ttf',
  ]);
}

Future<void> _pumpShell(
  WidgetTester tester, {
  required Size size,
  AuthProvider? auth,
  int tab = 0,
}) async {
  tester.view.physicalSize = size * 2;
  tester.view.devicePixelRatio = 2;
  tester.view.padding = const FakeViewPadding(top: 64, bottom: 32);
  addTearDown(tester.view.reset);

  final client = MockClient(serveSampleApi);
  final interceptor = MemoryInterceptor();
  final player = auth ?? AuthProvider();

  await tester.pumpWidget(
    RepaintBoundary(
      key: _shotKey,
      child: MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: player),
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
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme(),
          routes: {'/login': (_) => const Scaffold(body: Text('Login'))},
          home: const HomeScreen(),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  if (tab != 0) {
    await tester.tap(
      find.descendant(
        of: find.byType(AppNavBar),
        matching: find.text(_tabs[tab]),
      ),
    );
    await tester.pumpAndSettle();
  }
}

Future<void> _shot(WidgetTester tester, String name) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(_shotKey),
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    await File(
      'd:/flutter_tmp/shots/$name.png',
    ).writeAsBytes(data!.buffer.asUint8List());
  });
}

void main() {
  setUpAll(_loadFonts);

  const phone = Size(390, 844);

  Future<void> capture(
    WidgetTester tester,
    String name, {
    Size size = phone,
    bool signedIn = true,
    int tab = 0,
  }) async {
    debugDisableShadows = false;
    try {
      final auth = signedIn
          ? await signedInAuth(userId: 6, username: 'dara')
          : null;
      await _pumpShell(tester, size: size, auth: auth, tab: tab);
      await _shot(tester, name);
    } finally {
      debugDisableShadows = true;
    }
  }

  testWidgets('31 profile', (t) => capture(t, '31_profile', tab: 3));
  testWidgets(
    '32 profile full',
    (t) => capture(t, '32_profile_full', tab: 3, size: const Size(390, 1120)),
  );
  testWidgets(
    '33 profile guest',
    (t) => capture(t, '33_profile_guest', tab: 3, signedIn: false),
  );
  testWidgets('34 home nav', (t) => capture(t, '34_home_nav'));
  testWidgets('35 ranking nav', (t) => capture(t, '35_ranking_nav', tab: 2));
  testWidgets(
    '36 profile wide',
    (t) => capture(t, '36_profile_wide', tab: 3, size: const Size(1280, 800)),
  );
  testWidgets('37 levels nav', (t) => capture(t, '37_levels_nav', tab: 1));
}
