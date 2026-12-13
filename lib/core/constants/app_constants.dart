class AppConstants {
  AppConstants._();

  static const String appName = 'Pheakpkum';
  static const String appTagline = 'Khmer Word Puzzle';

  static const Duration animationDuration = Duration(milliseconds: 300);
  static const Duration splashDuration = Duration(seconds: 3);
  static const Duration loadingDuration = Duration(seconds: 2);

  static const int maxSelectedTiles = 2;

  static const String khmerFontFamily = 'KhmerUI';
}

class RouteNames {
  RouteNames._();

  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String register = '/register';
  static const String home = '/home';
  static const String levels = '/levels';
  static const String game = '/game';
  static const String gameResult = '/game-result';
  static const String levelComplete = '/level-complete';
  static const String profile = '/profile';
  static const String settings = '/settings';
  static const String leaderboard = '/leaderboard';
}
