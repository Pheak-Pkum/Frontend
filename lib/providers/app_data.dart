import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import 'auth_provider.dart';
import 'game_provider.dart';
import 'progress_provider.dart';

/// Loads what the main pages show: the levels for everyone, plus the stats and
/// progress of a signed-in player (guests have none, so theirs are cleared).
void loadAppData(BuildContext context) {
  final game = context.read<GameProvider>();
  final progress = context.read<ProgressProvider>();
  game.loadLevels();
  if (context.read<AuthProvider>().isAuthenticated) {
    game.loadStats();
    progress.loadProgress();
  } else {
    game.clearStats();
    progress.clear();
  }
}
