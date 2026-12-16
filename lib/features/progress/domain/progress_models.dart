/// A player's best result on one level, as reported by `GET /users/progress`.
class LevelProgress {
  const LevelProgress({
    required this.levelId,
    required this.title,
    required this.difficulty,
    required this.targetScore,
    this.bestScore = 0,
    this.bestStars = 0,
    this.attempts = 0,
    this.isCompleted = false,
    this.isUnlocked = false,
  });

  factory LevelProgress.fromJson(Map<String, dynamic> json) {
    return LevelProgress(
      levelId: json['level_id'] as int,
      title: json['title'] as String? ?? 'Level ${json['level_id']}',
      difficulty: json['difficulty'] as String? ?? 'Easy',
      targetScore: json['target_score'] as int? ?? 0,
      bestScore: json['best_score'] as int? ?? 0,
      bestStars: json['best_stars'] as int? ?? 0,
      attempts: json['attempts'] as int? ?? 0,
      isCompleted: json['is_completed'] as bool? ?? false,
      isUnlocked: json['is_unlocked'] as bool? ?? false,
    );
  }

  final int levelId;
  final String title;
  final String difficulty;
  final int targetScore;
  final int bestScore;
  final int bestStars;
  final int attempts;
  final bool isCompleted;
  final bool isUnlocked;

  bool get hasPlayed => attempts > 0;
}

/// The signed-in player's leaderboard position (`GET /leaderboard/me`).
class MyRank {
  const MyRank({this.rank, this.score = 0, this.totalPlayers = 0});

  factory MyRank.fromJson(Map<String, dynamic> json) {
    return MyRank(
      rank: json['rank'] as int?,
      score: json['score'] as int? ?? 0,
      totalPlayers: json['total_players'] as int? ?? 0,
    );
  }

  /// Null until the player has finished a game.
  final int? rank;
  final int score;
  final int totalPlayers;
}

/// How many stars a game earns. Mirrors the backend rule so the result dialog
/// can show them straight away; the server stays the source of truth.
int starsForMatches(int wordsMatched, int totalWords) {
  if (wordsMatched <= 0 || totalWords <= 0) return 0;
  final ratio = (wordsMatched / totalWords).clamp(0.0, 1.0);
  if (ratio >= 0.9) return 3;
  if (ratio >= 0.7) return 2;
  if (ratio >= 0.5) return 1;
  return 0;
}

/// A player's title, earned by total XP.
class PlayerTier {
  const PlayerTier._(this.name, this.minXp);

  static const List<PlayerTier> all = [
    PlayerTier._('Beginner', 0),
    PlayerTier._('Explorer', 100),
    PlayerTier._('Learner', 300),
    PlayerTier._('Scholar', 600),
    PlayerTier._('Expert', 1000),
    PlayerTier._('Master', 1500),
  ];

  final String name;
  final int minXp;

  /// The tier for [xp], with how far the player is towards the next one.
  static TierProgress progressFor(int xp) {
    final safeXp = xp < 0 ? 0 : xp;
    var index = 0;
    for (var i = 0; i < all.length; i++) {
      if (safeXp >= all[i].minXp) index = i;
    }
    final tier = all[index];
    final next = index + 1 < all.length ? all[index + 1] : null;
    final fraction = next == null
        ? 1.0
        : (safeXp - tier.minXp) / (next.minXp - tier.minXp);
    return TierProgress(
      tier: tier,
      next: next,
      xp: safeXp,
      fraction: fraction.clamp(0.0, 1.0),
    );
  }
}

class TierProgress {
  const TierProgress({
    required this.tier,
    required this.next,
    required this.xp,
    required this.fraction,
  });

  final PlayerTier tier;

  /// Null once the top tier is reached.
  final PlayerTier? next;
  final int xp;

  /// 0..1 progress from this tier to the next.
  final double fraction;

  int get xpToNext => next == null ? 0 : next!.minXp - xp;
}
