import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/features/home/domain/home_level.dart';
import 'package:frontend/features/levels/domain/game_level.dart';
import 'package:frontend/features/progress/domain/level_name.dart';
import 'package:frontend/features/progress/domain/progress_models.dart';

GameLevel _level(int id) => GameLevel(
  id: id,
  title: 'Level $id: Topic $id',
  difficulty: 'Easy',
  pieceCount: 12,
);

LevelProgress _progress(
  int id, {
  bool completed = false,
  bool unlocked = true,
  int attempts = 0,
}) => LevelProgress(
  levelId: id,
  title: 'Level $id',
  difficulty: 'Easy',
  targetScore: 600,
  attempts: attempts,
  isCompleted: completed,
  isUnlocked: unlocked,
);

void main() {
  group('LevelName.parse', () {
    test('splits the English name from the Khmer word', () {
      final name = LevelName.parse('Level 4: Nature & Sky (ធម្មជាតិ)');
      expect(name.english, 'Nature & Sky');
      expect(name.khmer, 'ធម្មជាតិ');
    });

    test('keeps a title without a Khmer part', () {
      final name = LevelName.parse('Level 2: Animals');
      expect(name.english, 'Animals');
      expect(name.khmer, isNull);
    });

    test('leaves an unusual title as it is', () {
      final name = LevelName.parse('Bonus round');
      expect(name.english, 'Bonus round');
      expect(name.khmer, isNull);
    });
  });

  group('HomeLevel', () {
    final levels = [_level(1), _level(2), _level(3)];

    test('without progress only the first level is open', () {
      final combined = HomeLevel.combine(levels, null);
      expect(combined.map((level) => level.isUnlocked), [true, false, false]);
      expect(HomeLevel.nextOf(combined)?.number, 1);
    });

    test('the next level is the first open one not cleared yet', () {
      final saved = {
        1: _progress(1, completed: true, attempts: 2),
        2: _progress(2, attempts: 1),
        3: _progress(3, unlocked: false),
      };
      final combined = HomeLevel.combine(levels, (id) => saved[id]);
      expect(combined.map((level) => level.isUnlocked), [true, true, false]);
      expect(HomeLevel.nextOf(combined)?.number, 2);
      expect(combined.first.hasPlayed, isTrue);
    });

    test('once everything is cleared the last level is next', () {
      final combined = HomeLevel.combine(
        levels,
        (id) => _progress(id, completed: true, attempts: 1),
      );
      expect(HomeLevel.nextOf(combined)?.number, 3);
    });

    test('no levels means no next level', () {
      expect(HomeLevel.nextOf(const []), isNull);
    });
  });
}
