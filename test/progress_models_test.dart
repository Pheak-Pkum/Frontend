import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/features/progress/domain/progress_models.dart';

void main() {
  group('starsForMatches', () {
    test('follows the same thresholds as the backend', () {
      expect(starsForMatches(0, 6), 0);
      expect(starsForMatches(2, 6), 0); // 33%
      expect(starsForMatches(3, 6), 1); // 50%
      expect(starsForMatches(4, 6), 1); // 67%
      expect(starsForMatches(5, 6), 2); // 83%
      expect(starsForMatches(6, 6), 3);
    });

    test('never exceeds 3 and ignores empty boards', () {
      expect(starsForMatches(12, 6), 3); // "Add Rows" can double the pairs
      expect(starsForMatches(3, 0), 0);
      expect(starsForMatches(-1, 6), 0);
    });
  });

  group('PlayerTier', () {
    test('starts at Beginner with no XP', () {
      final progress = PlayerTier.progressFor(0);

      expect(progress.tier.name, 'Beginner');
      expect(progress.fraction, 0);
      expect(progress.next!.name, 'Explorer');
      expect(progress.xpToNext, 100);
    });

    test('moves up exactly at each threshold', () {
      expect(PlayerTier.progressFor(99).tier.name, 'Beginner');
      expect(PlayerTier.progressFor(100).tier.name, 'Explorer');
      expect(PlayerTier.progressFor(299).tier.name, 'Explorer');
      expect(PlayerTier.progressFor(300).tier.name, 'Learner');
      expect(PlayerTier.progressFor(1500).tier.name, 'Master');
    });

    test('reports progress towards the next tier', () {
      final progress = PlayerTier.progressFor(200); // halfway from 100 to 300

      expect(progress.tier.name, 'Explorer');
      expect(progress.fraction, closeTo(0.5, 0.001));
      expect(progress.xpToNext, 100);
    });

    test('the top tier is full and has nothing to reach', () {
      final progress = PlayerTier.progressFor(99999);

      expect(progress.tier.name, 'Master');
      expect(progress.next, isNull);
      expect(progress.fraction, 1);
      expect(progress.xpToNext, 0);
    });

    test('treats negative XP as zero', () {
      expect(PlayerTier.progressFor(-50).xp, 0);
    });
  });

  group('JSON models', () {
    test('LevelProgress reads the API response', () {
      final level = LevelProgress.fromJson({
        'level_id': 2,
        'title': 'Level 2: Animals',
        'difficulty': 'Easy',
        'target_score': 700,
        'best_score': 300,
        'best_stars': 1,
        'attempts': 4,
        'is_completed': false,
        'is_unlocked': true,
      });

      expect(level.levelId, 2);
      expect(level.bestScore, 300);
      expect(level.bestStars, 1);
      expect(level.hasPlayed, isTrue);
      expect(level.isUnlocked, isTrue);
      expect(level.isCompleted, isFalse);
    });

    test('LevelProgress tolerates missing optional fields', () {
      final level = LevelProgress.fromJson({'level_id': 5});

      expect(level.title, 'Level 5');
      expect(level.hasPlayed, isFalse);
      expect(level.isUnlocked, isFalse);
    });

    test('MyRank allows "not ranked yet"', () {
      final unranked = MyRank.fromJson({
        'rank': null,
        'score': 0,
        'total_players': 3,
      });
      final ranked = MyRank.fromJson({
        'rank': 2,
        'score': 1400,
        'total_players': 3,
      });

      expect(unranked.rank, isNull);
      expect(ranked.rank, 2);
      expect(ranked.score, 1400);
      expect(ranked.totalPlayers, 3);
    });
  });
}
