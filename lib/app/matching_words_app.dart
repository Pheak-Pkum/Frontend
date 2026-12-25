import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../core/constants/app_constants.dart';
import '../core/network/auth_interceptor.dart';
import '../features/levels/domain/game_level.dart';
import '../features/levels/presentation/levels_screen.dart';
import '../features/progress/data/progress_service.dart';
import '../features/progress/presentation/leaderboard_screen.dart';
import '../providers/auth_provider.dart';
import '../providers/game_provider.dart';
import '../providers/progress_provider.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/home/home_landing_screen.dart';
import '../screens/home/home_page.dart';
import '../screens/loading/loading_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/splash/splash_screen.dart';
import '../services/auth_service.dart';
import '../services/game_service.dart';

class MatchingWordsApp extends StatelessWidget {
  const MatchingWordsApp({this.levelLoader, super.key});

  final Future<List<GameLevel>> Function()? levelLoader;

  /// Both services read and write the same secure-storage keys, so a token saved
  /// at login is the one sent when a game result is submitted.
  static AuthInterceptor _secureInterceptor() =>
      AuthInterceptor(storage: const FlutterSecureStorage());

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthProvider(
            authService: AuthService(interceptor: _secureInterceptor()),
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => GameProvider(
            gameService: GameService(interceptor: _secureInterceptor()),
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => ProgressProvider(
            progressService: ProgressService(interceptor: _secureInterceptor()),
            gameService: GameService(interceptor: _secureInterceptor()),
          ),
        ),
      ],
      child: MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme(),
        initialRoute: RouteNames.splash,
        routes: {
          RouteNames.splash: (context) => const SplashScreen(),
          RouteNames.loading: (context) => const LoadingScreen(),
          RouteNames.welcome: (context) => const HomeLandingScreen(),
          RouteNames.login: (context) => const LoginScreen(),
          RouteNames.register: (context) => const RegisterScreen(),
          RouteNames.leaderboard: (context) => const LeaderboardScreen(),
        },
        onGenerateRoute: (settings) {
          // The three tab pages fade quickly into each other.
          final Widget? tab = switch (settings.name) {
            RouteNames.home => const HomePage(),
            RouteNames.levels => LevelsScreen(levelLoader: levelLoader),
            RouteNames.profile => const ProfileScreen(),
            _ => null,
          };
          if (tab != null) {
            return PageRouteBuilder<void>(
              settings: settings,
              transitionDuration: const Duration(milliseconds: 220),
              reverseTransitionDuration: const Duration(milliseconds: 220),
              pageBuilder: (_, _, _) => tab,
              // A short fade, skipped when the system asks for less motion.
              transitionsBuilder: (context, animation, _, child) {
                if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
                  return child;
                }
                return FadeTransition(
                  opacity: CurvedAnimation(
                    parent: animation,
                    curve: Curves.easeOut,
                  ),
                  child: child,
                );
              },
            );
          }
          return MaterialPageRoute(builder: (context) => const SplashScreen());
        },
      ),
    );
  }
}
