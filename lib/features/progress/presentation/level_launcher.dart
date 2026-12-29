import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/storage/guest_storage_service.dart';
import '../../../models/game_models.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/game_provider.dart';
import '../../../providers/progress_provider.dart';
import '../../game/presentation/game_screen.dart';
import '../../levels/domain/game_level.dart';

/// Opens `levels[index]` in the game from anywhere in the app (for example the
/// Play button on Home). Signed-in players have the result saved to the backend
/// and their progress and rank refreshed; guests have their progress saved
/// locally via [GuestStorageService] so it can merge when they sign in later.
Future<void> playLevel(
  BuildContext context,
  List<GameLevel> levels,
  int index,
) async {
  if (index < 0 || index >= levels.length) return;

  final navigator = Navigator.of(context);
  final auth = context.read<AuthProvider>();
  final game = context.read<GameProvider>();
  final progress = context.read<ProgressProvider>();
  final guestStorage = GuestStorageService();

  Future<Map<String, dynamic>?> save(GameResult result) async {
    if (!auth.isAuthenticated) {
      final guestId = await guestStorage.getOrCreateGuestId();
      final payload = {
        'level_id': result.levelId,
        'score': result.score,
        'time_spent_seconds': result.timeSpentSeconds,
        'words_matched': result.wordsMatched,
        'total_words': result.totalWords,
        'is_completed': result.isCompleted,
        'is_target_reached': result.isTargetReached,
        'stars_earned': result.starsEarned,
      };
      await guestStorage.saveGuestResult(payload);
      unawaited(() async {
        await game.saveGuestResult(guestId, payload);
        await progress.loadLeaderboard(signedIn: false);
      }());
      unawaited(progress.loadProgress());
      return null;
    }

    final response = await game.saveResult(result);
    if (response != null) {
      unawaited(progress.loadProgress());
      unawaited(progress.loadLeaderboard(signedIn: true));
    }
    return response;
  }

  var current = index;
  while (current < levels.length) {
    final outcome = await navigator.push<String>(
      MaterialPageRoute<String>(
        builder: (_) => GameScreen(
          level: levels[current],
          hasNextLevel: current + 1 < levels.length,
          onResult: save,
        ),
      ),
    );
    if (outcome != 'next') return;
    current++;
  }
}
