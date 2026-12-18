import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../providers/auth_provider.dart';
import '../../../../providers/game_provider.dart';
import '../../../../providers/progress_provider.dart';
import 'player_progress_card.dart';

/// The progress card wired to the app's providers: a sign-in prompt for guests,
/// otherwise the signed-in player's tier, stars and next level.
class PlayerProgressSection extends StatelessWidget {
  const PlayerProgressSection({super.key, this.onContinue});

  /// When set, the card shows a button that continues with the next level.
  final VoidCallback? onContinue;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (!auth.isAuthenticated) {
      return GuestProgressCard(
        onSignIn: () =>
            Navigator.of(context)
                .pushNamedAndRemoveUntil('/login', (_) => false),
      );
    }

    final stats = context.watch<GameProvider>().stats;
    final progress = context.watch<ProgressProvider>();

    return PlayerProgressCard(
      xp: stats?.totalXP ?? 0,
      stars: progress.totalStars,
      maxStars: progress.maxStars,
      completedLevels: progress.completedCount,
      totalLevels: progress.levels.length,
      continueLabel: _continueLabel(progress),
      onContinue: onContinue,
    );
  }

  String _continueLabel(ProgressProvider progress) {
    final next = progress.nextLevel;
    if (next == null) return 'Start playing';
    if (next.isCompleted) return 'Replay levels';
    if (!next.hasPlayed && next.levelId == 1) return 'Start Level 1';
    return 'Continue · Level ${next.levelId}';
  }
}
