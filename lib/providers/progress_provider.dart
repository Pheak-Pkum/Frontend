import 'package:flutter/foundation.dart';

import '../features/progress/data/progress_service.dart';
import '../features/progress/domain/progress_models.dart';
import '../models/game_models.dart';
import '../services/game_service.dart';

/// Per-level progress for the level map, plus the leaderboard.
class ProgressProvider extends ChangeNotifier {
  ProgressProvider({ProgressService? progressService, GameService? gameService})
    : _progressService = progressService ?? ProgressService(),
      _gameService = gameService ?? GameService();

  final ProgressService _progressService;
  final GameService _gameService;

  List<LevelProgress> _levels = const [];
  List<LeaderboardEntry> _leaderboard = const [];
  MyRank? _myRank;
  bool _isLoadingLeaderboard = false;
  bool _leaderboardLoaded = false;
  String? _leaderboardError;
  bool _disposed = false;

  List<LevelProgress> get levels => _levels;
  List<LeaderboardEntry> get leaderboard => _leaderboard;

  /// Null for guests, before the first game, and while loading.
  MyRank? get myRank => _myRank;
  bool get isLoadingLeaderboard => _isLoadingLeaderboard;

  /// True once a leaderboard request has finished successfully (stays true if a
  /// later refresh fails, so the last good board remains visible).
  bool get hasLeaderboard => _leaderboardLoaded;
  String? get leaderboardError => _leaderboardError;

  LevelProgress? progressFor(int levelId) {
    for (final level in _levels) {
      if (level.levelId == levelId) return level;
    }
    return null;
  }

  int get totalStars => _levels.fold(0, (sum, level) => sum + level.bestStars);
  int get maxStars => _levels.length * 3;
  int get completedCount => _levels.where((level) => level.isCompleted).length;

  /// The level to play next: the first open level that is not cleared yet,
  /// or the last level once everything is cleared. Null before progress loads.
  LevelProgress? get nextLevel {
    if (_levels.isEmpty) return null;
    for (final level in _levels) {
      if (level.isUnlocked && !level.isCompleted) return level;
    }
    return _levels.last;
  }

  /// Fetches the signed-in player's level progress. Guests (or an expired
  /// session) end up with no progress rather than an error.
  Future<void> loadProgress() async {
    try {
      _levels = await _progressService.getLevelProgress();
    } on NotSignedInException {
      _levels = const [];
    } catch (_) {
      // Keep whatever we had; the level list still works offline.
      return;
    }
    _notify();
  }

  Future<void> loadLeaderboard({required bool signedIn}) async {
    _isLoadingLeaderboard = true;
    _leaderboardError = null;
    _notify();

    try {
      _leaderboard = await _gameService.getLeaderboard(limit: 50);
      _leaderboardLoaded = true;
    } catch (_) {
      // Keep showing the last good board if we have one.
      _leaderboardError =
          'Could not load the leaderboard. Check your connection.';
    }

    if (signedIn) {
      try {
        _myRank = await _progressService.getMyRank();
      } catch (_) {
        _myRank = null;
      }
    } else {
      _myRank = null;
    }

    _isLoadingLeaderboard = false;
    _notify();
  }

  /// Forget everything tied to the previous player (guest, or after sign-out).
  void clear() {
    if (_levels.isEmpty && _myRank == null) return;
    _levels = const [];
    _myRank = null;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _progressService.close();
    _gameService.close();
    super.dispose();
  }
}
