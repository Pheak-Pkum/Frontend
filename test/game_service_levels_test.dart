import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/providers/game_provider.dart';
import 'package:frontend/services/game_service.dart';
import 'package:http/testing.dart';

import 'helpers/test_support.dart';

/// `GET /levels` returns summaries only: no grid size, row limit, target score
/// or tiles (those come from `GET /levels/{id}`).
List<Map<String, dynamic>> _summaries() => [
  {
    'id': 1,
    'title': 'Level 1: Family & People',
    'difficulty': 'Easy',
    'piece_count': 12,
    'time_limit_seconds': 60,
  },
  {
    'id': 2,
    'title': 'Level 2: Animals',
    'difficulty': 'Easy',
    'piece_count': 14,
    'time_limit_seconds': 60,
  },
];

GameService _service() => GameService(
  client: MockClient((request) async => jsonResponse(_summaries())),
  interceptor: MemoryInterceptor(),
);

void main() {
  test('getLevels reads the level summaries the server really sends', () async {
    final levels = await _service().getLevels();

    expect(levels, hasLength(2));
    expect(levels.first.id, 1);
    expect(levels.first.title, 'Level 1: Family & People');
    expect(levels.first.pieceCount, 12);
    expect(levels.last.timeLimitSeconds, 60);
  });

  test(
    'the provider fills its list so Home can show the level cards',
    () async {
      final provider = GameProvider(gameService: _service());

      await provider.loadLevels();

      expect(provider.error, isNull);
      expect(provider.levels.map((l) => l.id), [1, 2]);
    },
  );
}
