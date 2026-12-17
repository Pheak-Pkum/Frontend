import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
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
      case 'beginner':
      case 'easy':
        return AppTheme.beginnerColor;
      case 'medium':
        return AppTheme.mediumColor;
      case 'hard':
        return AppTheme.hardColor;
      default:
        return AppTheme.secondary;
    }
  }

  String _difficultyLabel(String difficulty) {
    switch (difficulty.toLowerCase()) {
      case 'easy':
        return AppStrings.levelEasy;
      case 'medium':
        return AppStrings.levelMedium;
      case 'hard':
        return AppStrings.levelHard;
      default:
        return difficulty;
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
      backgroundColor: AppTheme.bgTop,
      body: Container(
        decoration: const BoxDecoration(gradient: AppTheme.screenGradient),
        child: SafeArea(
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(24),
                  ),
                  boxShadow: AppTheme.cardShadow,
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            AppStrings.levelsTitle,
                            style: AppTheme.kText(
                              size: 20,
                              weight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (savedProgress != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.secondaryLight,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.star_rounded,
                                  color: AppTheme.secondary,
                                  size: 16,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '${savedProgress.totalStars}/${savedProgress.maxStars}',
                                  style: AppTheme.kText(
                                    size: 14,
                                    weight: FontWeight.w700,
                                    color: AppTheme.secondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        IconButton(
                          onPressed: _reload,
                          tooltip: 'Refresh levels',
                          icon: const Icon(Icons.refresh_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      AppStrings.levelsSubtitle,
                      textAlign: TextAlign.center,
                      style: AppTheme.kText(
                        size: 14,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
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
                        message:
                            'Check that the API is running.\n${snapshot.error}',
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
                              level.id <= _unlockedUpTo ||
                              (saved?.isUnlocked ?? false);
                          final isCompleted =
                              _completedLevels.contains(level.id) ||
                              (saved?.isCompleted ?? false);
                          final badgeColor = _difficultyColor(level.difficulty);

                          return Opacity(
                            opacity: isUnlocked ? 1 : 0.55,
                            child: Container(
                              decoration: BoxDecoration(
                                color: AppTheme.surface,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: AppTheme.secondaryLight,
                                ),
                                boxShadow: isUnlocked
                                    ? AppTheme.cardShadow
                                    : null,
                              ),
                              child: Material(
                                color: Colors.transparent,
                                borderRadius: BorderRadius.circular(16),
                                clipBehavior: Clip.antiAlias,
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 8,
                                  ),
                                  leading: Container(
                                    width: 48,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      color: badgeColor.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Center(
                                      child: isCompleted
                                          ? const Icon(
                                              Icons.check_rounded,
                                              color: AppTheme.success,
                                            )
                                          : isUnlocked
                                          ? Text(
                                              '${level.id}',
                                              style: AppTheme.kText(
                                                size: 18,
                                                weight: FontWeight.w700,
                                                color: badgeColor,
                                              ),
                                            )
                                          : const Icon(
                                              Icons.lock_rounded,
                                              size: 18,
                                              color: AppTheme.textSecondary,
                                            ),
                                    ),
                                  ),
                                  title: Text(
                                    level.title,
                                    style: AppTheme.kText(
                                      size: 15,
                                      weight: FontWeight.w700,
                                    ),
                                  ),
                                  subtitle: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.only(top: 6),
                                        child: Wrap(
                                          spacing: 8,
                                          runSpacing: 4,
                                          crossAxisAlignment:
                                              WrapCrossAlignment.center,
                                          children: [
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 2,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: badgeColor.withValues(
                                                  alpha: 0.12,
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                _difficultyLabel(
                                                  level.difficulty,
                                                ),
                                                style: AppTheme.kText(
                                                  size: 11,
                                                  weight: FontWeight.w600,
                                                  color: badgeColor,
                                                ),
                                              ),
                                            ),
                                            Text(
                                              '${level.pieceCount} tiles',
                                              style: AppTheme.kText(
                                                size: 12,
                                                color: AppTheme.textSecondary,
                                              ),
                                            ),
                                            Text(
                                              _formatSeconds(
                                                level.timeLimitSeconds,
                                              ),
                                              style: AppTheme.kText(
                                                size: 12,
                                                color: AppTheme.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (saved != null && saved.hasPlayed)
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            top: 8,
                                          ),
                                          child: LevelProgressLine(
                                            progress: saved,
                                          ),
                                        ),
                                    ],
                                  ),
                                  trailing: Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: isUnlocked
                                          ? AppTheme.secondary
                                          : AppTheme.secondaryLight,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      isUnlocked
                                          ? Icons.play_arrow_rounded
                                          : Icons.lock_rounded,
                                      color: isUnlocked
                                          ? Colors.white
                                          : AppTheme.textSecondary,
                                    ),
                                  ),
                                  onTap: () {
                                    if (!isUnlocked) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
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
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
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
