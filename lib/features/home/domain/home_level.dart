import '../../levels/domain/game_level.dart';
import '../../progress/domain/level_name.dart';
import '../../progress/domain/progress_models.dart';

/// A level as Home shows it: the level itself plus the player's progress on it.
class HomeLevel {
  HomeLevel({
    required this.level,
    required this.index,
    required this.isUnlocked,
    this.progress,
  }) : name = LevelName.parse(level.title);

  final GameLevel level;

  /// Position in the level list.
  final int index;
  final bool isUnlocked;

  /// Null for guests and before the player's progress has loaded.
  final LevelProgress? progress;
  final LevelName name;

  int get number => level.id;
  bool get isCompleted => progress?.isCompleted ?? false;
  bool get hasPlayed => progress?.hasPlayed ?? false;
  int get stars => progress?.bestStars ?? 0;
  int get bestScore => progress?.bestScore ?? 0;

  /// Combines the level list with saved progress. Without progress (guests, or
  /// before it loads) only the first level is open, as on the Levels tab.
  static List<HomeLevel> combine(
    List<GameLevel> levels,
    LevelProgress? Function(int levelId)? progressFor,
  ) {
    return [
      for (final (index, level) in levels.indexed)
        _withProgress(level, index, progressFor?.call(level.id)),
    ];
  }

  static HomeLevel _withProgress(
    GameLevel level,
    int index,
    LevelProgress? saved,
  ) {
    return HomeLevel(
      level: level,
      index: index,
      progress: saved,
      isUnlocked: saved?.isUnlocked ?? index == 0,
    );
  }

  /// The level to play next: the first open level not cleared yet, or the
  /// last one once everything is cleared. Null when there are no levels.
  static HomeLevel? nextOf(List<HomeLevel> levels) {
    if (levels.isEmpty) return null;
    for (final level in levels) {
      if (level.isUnlocked && !level.isCompleted) return level;
    }
    return levels.last;
  }
}
