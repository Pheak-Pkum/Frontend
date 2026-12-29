import 'package:flutter/foundation.dart';

import '../core/storage/guest_storage_service.dart';
import '../features/progress/data/progress_service.dart';
import '../features/progress/domain/progress_models.dart';
import '../models/game_models.dart';
import '../services/game_service.dart';

/// Per-level progress for the level map, plus the leaderboard.
class ProgressProvider extends ChangeNotifier {
  ProgressProvider({
    ProgressService? progressService,
    GameService? gameService,
    GuestStorageService? guestStorage,
  }) : _progressService = progressService ?? ProgressService(),
       _gameService = gameService ?? GameService(),
       _guestStorage = guestStorage ?? GuestStorageService();

  final ProgressService _progressService;
  final GameService _gameService;
  final GuestStorageService _guestStorage;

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

  String? _currentGuestUsername;

  String? get currentGuestUsername => _currentGuestUsername;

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

  /// Fetches the signed-in player's level progress, or restores saved guest
  /// progress from [GuestStorageService] when playing as a guest.
  Future<void> loadProgress() async {
    try {
      _levels = await _progressService.getLevelProgress();
    } on NotSignedInException {
      _levels = await _loadGuestLevelProgress();
    } catch (_) {
      // Keep whatever we had; the level list still works offline.
      return;
    }
    _notify();
  }

  /// Ensures [currentGuestUsername] is populated for a guest session
  /// without needing to fetch the leaderboard first.
  Future<String> loadGuestUsername() async {
    final guestId = await _guestStorage.getOrCreateGuestId();
    final prefix = guestId.length >= 6 ? guestId.substring(0, 6) : guestId;
    final guestName = 'Guest $prefix';
    if (_currentGuestUsername != guestName) {
      _currentGuestUsername = guestName;
      _notify();
    }
    return guestName;
  }

  Future<List<LevelProgress>> _loadGuestLevelProgress() async {
    final guestResults = await _guestStorage.loadGuestResults();
    if (guestResults.isEmpty) return const [];

    final byLevel = <int, Map<String, dynamic>>{
      for (final r in guestResults) (r['level_id'] as int): r,
    };

    final maxLevelId = byLevel.keys.reduce((a, b) => a > b ? a : b);
    final totalLevels = maxLevelId > 6 ? maxLevelId : 6;

    final restored = <LevelProgress>[];
    for (var id = 1; id <= totalLevels; id++) {
      final result = byLevel[id];
      final prevCompleted =
          id == 1 || (byLevel[id - 1]?['is_completed'] == true);
      final isCompleted = result?['is_completed'] == true;

      restored.add(
        LevelProgress(
          levelId: id,
          title: 'Level $id',
          difficulty: 'Easy',
          targetScore: 0,
          bestScore: (result?['score'] as int?) ?? 0,
          bestStars: (result?['stars_earned'] as int?) ?? 0,
          attempts: result != null ? 1 : 0,
          isCompleted: isCompleted,
          isUnlocked: prevCompleted || result != null,
        ),
      );
    }
    return restored;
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
      _currentGuestUsername = null;
      try {
        _myRank = await _progressService.getMyRank();
      } catch (_) {
        _myRank = null;
      }
    } else {
      final guestId = await _guestStorage.getOrCreateGuestId();
      final prefix = guestId.length >= 6 ? guestId.substring(0, 6) : guestId;
      final guestName = 'Guest $prefix';

      _currentGuestUsername = 'Guest $prefix';

      LeaderboardEntry? match;
      for (final entry in _leaderboard) {
        if (entry.userId < 0 && entry.username == guestName) {
          match = entry;
          break;
        }
      }

      if (match != null) {
        _myRank = MyRank(
          rank: match.rank,
          score: match.score,
          totalPlayers: _leaderboard.length,
        );
      } else {
        _myRank = null;
      }
    }

    _isLoadingLeaderboard = false;
    _notify();
  }

  /// Forget everything tied to the previous player (guest, or after sign-out).
  void clear() {
    if (_levels.isEmpty && _myRank == null && _currentGuestUsername == null) {
      return;
    }
    _levels = const [];
    _myRank = null;
    _currentGuestUsername = null;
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
