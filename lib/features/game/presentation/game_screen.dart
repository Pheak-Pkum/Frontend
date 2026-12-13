import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/game_tile.dart';
import '../../levels/domain/game_level.dart';
import '../../../providers/game_provider.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({required this.level, super.key});

  final GameLevel level;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  bool _resultShown = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<GameProvider>().startLevel(widget.level.id);
    });
  }

  Future<void> _showResult(GameProvider game) async {
    if (_resultShown) return;
    _resultShown = true;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: Text(game.isGameCompleted ? 'Level complete' : 'Time is up'),
        content: Text(
          '${game.wordsMatched} words matched\nScore: ${game.score}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              game.restartLevel();
              setState(() => _resultShown = false);
            },
            child: const Text('Play again'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.level.title),
        actions: [
          Consumer<GameProvider>(
            builder: (_, game, _) => Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Text(
                  '${game.timeRemaining}s',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Consumer<GameProvider>(
        builder: (context, game, child) {
          if (game.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (game.error != null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off_rounded, size: 48),
                    const SizedBox(height: 16),
                    Text(
                      'Could not start the level',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(game.error!, textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => game.startLevel(widget.level.id),
                      child: const Text('Try again'),
                    ),
                  ],
                ),
              ),
            );
          }

          if (!game.isGameActive &&
              !game.isGameCompleted &&
              game.timeRemaining == 0 &&
              game.tiles.isNotEmpty) {
            WidgetsBinding.instance.addPostFrameCallback(
              (_) => _showResult(game),
            );
          } else if (game.isGameCompleted) {
            WidgetsBinding.instance.addPostFrameCallback(
              (_) => _showResult(game),
            );
          }

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _Stat(label: 'Score', value: '${game.score}'),
                      _Stat(
                        label: 'Matched',
                        value: '${game.wordsMatched}/${game.totalWords}',
                      ),
                      _Stat(label: 'Target', value: '${game.targetScore}'),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Expanded(
                    child: GridView.builder(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount:
                            (game.currentLevel?.gridColumns ?? 9) > 6 ? 4 : 3,
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        childAspectRatio: 1,
                      ),
                      itemCount: game.tiles.length,
                      itemBuilder: (context, index) {
                        final tile = game.tiles[index];
                        return GameTile(
                          tile: tile,
                          isSelected: tile.isSelected,
                          isMatched: tile.isMatched,
                          onTap: () => game.selectTile(index),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: AppTheme.ink,
          ),
        ),
        Text(label, style: const TextStyle(color: AppTheme.textSecondary)),
      ],
    );
  }
}
