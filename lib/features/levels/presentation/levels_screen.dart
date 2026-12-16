import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../models/game_models.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/game_provider.dart';
import '../../../providers/progress_provider.dart';
import '../../game/presentation/game_screen.dart';
import '../../progress/presentation/widgets/level_progress_line.dart';
import '../data/level_api.dart';
import '../domain/game_level.dart';

class LevelsScreen extends StatefulWidget {
  const LevelsScreen({this.levelLoader, super.key});

  final Future<List<GameLevel>> Function()? levelLoader;

  @override
  State<LevelsScreen> createState() => _LevelsScreenState();
}

class _LevelsScreenState extends State<LevelsScreen> {
  final LevelApi _levelApi = LevelApi();
  late Future<List<GameLevel>> _levels;

  int _unlockedUpTo = 1;
  final Set<int> _completedLevels = {};

  @override
  void initState() {
    super.initState();
    _levels = _fetchLevels();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshProgress());
  }

  /// Pulls the signed-in player's saved progress (stars, best scores, unlocks).
  /// The providers are optional so the screen also works on its own.
  void _refreshProgress() {
    if (!mounted) return;
    final auth = context.read<AuthProvider?>();
    final progress = context.read<ProgressProvider?>();
    if (auth == null || progress == null) return;

    if (auth.isAuthenticated) {
      progress.loadProgress();
    } else {
      progress.clear();
    }
  }

  @override
  void dispose() {
    _levelApi.close();
    super.dispose();
  }

  void _reload() {
    setState(() {
      _levels = _fetchLevels();
    });
  }

  Future<List<GameLevel>> _fetchLevels() {
    return widget.levelLoader?.call() ?? _levelApi.fetchLevels();
  }

  Color _difficultyColor(String difficulty) {
    switch (difficulty.toLowerCase()) {
      case 'easy':
        return Colors.green;
      case 'medium':
        return Colors.orange;
      case 'hard':
        return Colors.red;
      default:
        return Colors.blueGrey;
    }
  }

  String _formatSeconds(int totalSeconds) {
    final mins = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  /// Saves a finished game to the signed-in player's account. Guests play
  /// without saving, so they get null.
  Future<Map<String, dynamic>?> _saveResult(GameResult result) async {
    if (!context.read<AuthProvider>().isAuthenticated) return null;
    final response = await context.read<GameProvider>().saveResult(result);
    if (response != null && mounted) {
      // Refresh stars, best scores and unlocks now that the result is stored.
      context.read<ProgressProvider?>()?.loadProgress();
    }
    return response;
  }

  Future<void> _openLevel(List<GameLevel> allLevels, int index) async {
    final level = allLevels[index];
    final nextLevel = (index + 1 < allLevels.length)
        ? allLevels[index + 1]
        : null;

    final result = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (context) => GameScreen(
          level: level,
          hasNextLevel: nextLevel != null,
          onResult: _saveResult,
        ),
      ),
    );

    if (!mounted) return;

    if (result == 'completed' || result == 'next') {
      setState(() {
        _completedLevels.add(level.id);
        if (level.id + 1 > _unlockedUpTo) {
          _unlockedUpTo = level.id + 1;
        }
      });

      if (result == 'next' && nextLevel != null) {
        await _openLevel(allLevels, index + 1);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final savedProgress = context.watch<ProgressProvider?>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Matching Words'),
        actions: [
          IconButton(
            onPressed: () {
              setState(() {
                _unlockedUpTo = _unlockedUpTo >= 6 ? 1 : 6;
              });
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    _unlockedUpTo >= 6
                        ? 'Demo Mode: All levels unlocked'
                        : 'Progression reset to Level 1',
                  ),
                  duration: const Duration(seconds: 1),
                ),
              );
            },
            tooltip: 'Toggle Unlock All (Demo)',
            icon: Icon(
              _unlockedUpTo >= 6
                  ? Icons.lock_open_rounded
                  : Icons.lock_outline_rounded,
            ),
          ),
          IconButton(
            onPressed: _reload,
            tooltip: 'Refresh levels',
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: FutureBuilder<List<GameLevel>>(
          future: _levels,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return _MessageState(
                icon: Icons.cloud_off_rounded,
                title: 'Could not load levels',
                message: 'Check that the API is running.\n${snapshot.error}',
                actionLabel: 'Try again',
                onAction: _reload,
              );
            }

            if (!snapshot.hasData) {
              return _MessageState(
                icon: Icons.error_outline_rounded,
                title: 'No level data was returned',
                message: 'Refresh the level list and try again.',
                actionLabel: 'Refresh',
                onAction: _reload,
              );
            }

            final levels = snapshot.data!;
            if (levels.isEmpty) {
              return _MessageState(
                icon: Icons.extension_rounded,
                title: 'Your Khmer word journey starts here',
                message: 'No levels have been published yet.',
                actionLabel: 'Refresh',
                onAction: _reload,
              );
            }

            return RefreshIndicator(
              onRefresh: () async => _reload(),
              child: ListView.separated(
                padding: const EdgeInsets.all(20),
                itemCount: levels.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final level = levels[index];
                  final saved = savedProgress?.progressFor(level.id);
                  final isUnlocked =
                      level.id <= _unlockedUpTo || (saved?.isUnlocked ?? false);
                  final isCompleted =
                      _completedLevels.contains(level.id) ||
                      (saved?.isCompleted ?? false);
                  final badgeColor = _difficultyColor(level.difficulty);

                  return Opacity(
                    opacity: isUnlocked ? 1.0 : 0.55,
                    child: Card(
                      elevation: isUnlocked ? 1.5 : 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        leading: CircleAvatar(
                          backgroundColor: isCompleted
                              ? Colors.green.shade100
                              : isUnlocked
                              ? null
                              : Colors.grey.shade300,
                          child: isCompleted
                              ? const Icon(
                                  Icons.check_rounded,
                                  color: Colors.green,
                                )
                              : isUnlocked
                              ? Text(
                                  '${level.id}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                )
                              : const Icon(
                                  Icons.lock_rounded,
                                  size: 18,
                                  color: Colors.black54,
                                ),
                        ),
                        title: Text(
                          level.title,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: badgeColor.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      level.difficulty,
                                      style: TextStyle(
                                        color: badgeColor,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text('${level.pieceCount} tiles'),
                                  const SizedBox(width: 8),
                                  const Icon(Icons.timer_outlined, size: 14),
                                  const SizedBox(width: 3),
                                  Text(_formatSeconds(level.timeLimitSeconds)),
                                ],
                              ),
                            ),
                            if (saved != null && saved.hasPlayed)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: LevelProgressLine(progress: saved),
                              ),
                          ],
                        ),
                        trailing: Icon(
                          isUnlocked
                              ? Icons.arrow_forward_ios_rounded
                              : Icons.lock_rounded,
                          size: 16,
                        ),
                        onTap: () {
                          if (!isUnlocked) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Complete Level ${level.id - 1} first to unlock!',
                                ),
                                duration: const Duration(seconds: 2),
                              ),
                            );
                            return;
                          }
                          _openLevel(levels, index);
                        },
                      ),
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}

class _MessageState extends StatelessWidget {
  const _MessageState({
    required this.icon,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 52, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 20),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 20),
            FilledButton(onPressed: onAction, child: Text(actionLabel)),
          ],
        ),
      ),
    );
  }
}
