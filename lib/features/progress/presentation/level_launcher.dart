import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../models/game_models.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/game_provider.dart';
import '../../../providers/progress_provider.dart';
import '../../game/presentation/game_screen.dart';
import '../../levels/domain/game_level.dart';

/// Opens `levels[index]` in the game from anywhere in the app (for example the
/// Play button on Home). Works like the Levels tab: signed-in players have the
/// result saved and their progress and rank refreshed, guests play without
/// saving, and "Next Level" goes straight on to the following level.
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

  Future<Map<String, dynamic>?> save(GameResult result) async {
    if (!auth.isAuthenticated) return null;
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
