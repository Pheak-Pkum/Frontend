import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../models/game_models.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/game_provider.dart';
import '../../../providers/progress_provider.dart';
import '../../../services/game_service.dart';
import '../../game/presentation/game_screen.dart';
import '../../home/presentation/widgets/app_nav_bar.dart';
import '../../progress/presentation/widgets/content_width.dart';
import '../domain/game_level.dart';

/// The Level tab: pick a difficulty (Easy, Medium, Hard) and play. Each card
/// groups the levels of that difficulty; tapping it opens the first level in
/// the group that is unlocked and not yet cleared.
class LevelsScreen extends StatefulWidget {
  const LevelsScreen({this.levelLoader, super.key});

  final Future<List<GameLevel>> Function()? levelLoader;

  @override
  State<LevelsScreen> createState() => _LevelsScreenState();
}

class _LevelsScreenState extends State<LevelsScreen> {
  final GameService _gameService = GameService();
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
      context.read<GameProvider?>()?.loadStats();
    } else {
      progress.clear();
    }
  }

  @override
  void dispose() {
    _gameService.close();
    super.dispose();
  }

  void _reload() {
    setState(() {
      _levels = _fetchLevels();
    });
  }

  Future<List<GameLevel>> _fetchLevels() {
    return widget.levelLoader?.call() ?? _gameService.getLevels();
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

  bool _isUnlocked(GameLevel level, ProgressProvider? progress) =>
      level.id <= _unlockedUpTo ||
      (progress?.progressFor(level.id)?.isUnlocked ?? false);

  bool _isCompleted(GameLevel level, ProgressProvider? progress) =>
      _completedLevels.contains(level.id) ||
      (progress?.progressFor(level.id)?.isCompleted ?? false);

  /// The levels of each difficulty, Easy then Medium then Hard (any other
  /// difficulty name follows, in the order the server sent it).
  List<_Group> _groupLevels(List<GameLevel> levels) {
    final byKey = <String, List<int>>{};
    for (var i = 0; i < levels.length; i++) {
      byKey.putIfAbsent(_keyOf(levels[i].difficulty), () => []).add(i);
    }
    const known = ['easy', 'medium', 'hard'];
    final keys = [
      ...known.where(byKey.containsKey),
      ...byKey.keys.where((k) => !known.contains(k)),
    ];
    return [
      for (final key in keys)
        _Group(
          style: _DifficultyStyle.of(key, levels[byKey[key]!.first].difficulty),
          indices: byKey[key]!,
        ),
    ];
  }

  static String _keyOf(String difficulty) {
    final key = difficulty.toLowerCase();
    return key == 'beginner' ? 'easy' : key;
  }

  /// Stars for a difficulty: the average of the best stars over its levels.
  int _starsFor(_Group group, List<GameLevel> levels, ProgressProvider? p) {
    if (p == null) return 0;
    var total = 0;
    for (final i in group.indices) {
      total += p.progressFor(levels[i].id)?.bestStars ?? 0;
    }
    return (total / group.indices.length).floor().clamp(0, 3);
  }

  void _playGroup(
    _Group group,
    List<GameLevel> levels,
    ProgressProvider? progress,
  ) {
    final open = [
      for (final i in group.indices)
        if (_isUnlocked(levels[i], progress)) i,
    ];
    if (open.isEmpty) {
      final first = levels[group.indices.first];
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Complete Level ${first.id - 1} first to unlock!'),
            duration: const Duration(seconds: 2),
          ),
        );
      return;
    }
    final next = open.firstWhere(
      (i) => !_isCompleted(levels[i], progress),
      orElse: () => open.first,
    );
    _openLevel(levels, next);
  }

  @override
  Widget build(BuildContext context) {
    final progress = context.watch<ProgressProvider?>();
    final xp = context.watch<GameProvider?>()?.stats?.totalXP ?? 0;

    return Scaffold(
      backgroundColor: AppTheme.canvas,
      bottomNavigationBar: const AppNavBar(currentIndex: 1),
      body: SafeArea(
        child: ContentWidth(
          child: Column(
            children: [
              _Header(xp: xp),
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

                    final groups = _groupLevels(levels);
                    return RefreshIndicator(
                      onRefresh: () async => _reload(),
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(20, 36, 20, 24),
                        children: [
                          Text(
                            'ជ្រើសរើសកម្រិតលំបាក',
                            style: AppTheme.kText(
                              size: 22,
                              weight: FontWeight.w800,
                              color: AppTheme.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Pick a difficulty to start playing',
                            style: AppTheme.kText(
                              size: 14,
                              weight: FontWeight.w500,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 18),
                          for (final group in groups) ...[
                            _DifficultyCard(
                              style: group.style,
                              stars: _starsFor(group, levels, progress),
                              locked: !group.indices.any(
                                (i) => _isUnlocked(levels[i], progress),
                              ),
                              onTap: () => _playGroup(group, levels, progress),
                            ),
                            const SizedBox(height: 18),
                          ],
                        ],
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

class _Group {
  const _Group({required this.style, required this.indices});

  final _DifficultyStyle style;

  /// Positions of this difficulty's levels in the full level list.
  final List<int> indices;
}

/// Colors, icon and Khmer copy for one difficulty.
class _DifficultyStyle {
  const _DifficultyStyle({
    required this.label,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconFill,
    required this.iconInk,
    required this.border,
    required this.edge,
    required this.chipFill,
    required this.chipInk,
    required this.playFill,
    required this.playEdge,
    required this.playInk,
  });

  final String label;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color iconFill;
  final Color iconInk;
  final Color border;
  final Color edge;
  final Color chipFill;
  final Color chipInk;
  final Color playFill;
  final Color playEdge;
  final Color playInk;

  static _DifficultyStyle of(String key, String rawLabel) {
    switch (key) {
      case 'medium':
        return const _DifficultyStyle(
          label: 'Medium',
          title: 'មធ្យម',
          subtitle: 'ពាក្យមធ្យម • ៤–៥ អក្សរ',
          icon: Icons.bolt_rounded,
          iconFill: AppTheme.accentYellow,
          iconInk: AppTheme.ink,
          border: Color(0xFFFFE08A),
          edge: Color(0xFFF2C233),
          chipFill: Color(0xFFFFE9A6),
          chipInk: Color(0xFF7A5A00),
          playFill: AppTheme.accentYellow,
          playEdge: AppTheme.accentYellowDark,
          playInk: AppTheme.ink,
        );
      case 'hard':
        return const _DifficultyStyle(
          label: 'Hard',
          title: 'លំបាក',
          subtitle: 'ពាក្យវែង • ៦+ អក្សរ',
          icon: Icons.local_fire_department_rounded,
          iconFill: AppTheme.accentOrange,
          iconInk: AppTheme.ink,
          border: Color(0xFFFFD2B3),
          edge: Color(0xFFFFB98A),
          chipFill: Color(0xFFFFE0CC),
          chipInk: Color(0xFFB4500F),
          playFill: AppTheme.accentOrange,
          playEdge: AppTheme.accentOrangeDark,
          playInk: AppTheme.ink,
        );
      case 'easy':
        return _easy('Easy');
      default:
        return _easy(rawLabel);
    }
  }

  static _DifficultyStyle _easy(String label) => _DifficultyStyle(
    label: label,
    title: 'ងាយស្រួល',
    subtitle: 'ពាក្យខ្លី • ២–៣ អក្សរ',
    icon: Icons.sentiment_satisfied_alt_rounded,
    iconFill: const Color(0xFFCDE9FF),
    iconInk: AppTheme.ink,
    border: const Color(0xFFBFE4FF),
    edge: const Color(0xFF7FCFFF),
    chipFill: const Color(0xFFCDE9FF),
    chipInk: AppTheme.primary,
    playFill: AppTheme.primary,
    playEdge: AppTheme.primaryDark,
    playInk: Colors.white,
  );
}

class _Header extends StatelessWidget {
  const _Header({required this.xp});

  final int xp;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFFCDE9FF),
              borderRadius: BorderRadius.circular(16),
              boxShadow: const [
                BoxShadow(color: Color(0xFF7FCFFF), offset: Offset(0, 3)),
              ],
            ),
            child: const Icon(
              Icons.grid_view_rounded,
              size: 22,
              color: AppTheme.ink,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'កម្រិតលេង',
                  style: AppTheme.kText(
                    size: 18,
                    weight: FontWeight.w800,
                    color: AppTheme.ink,
                  ).copyWith(height: 1.2),
                ),
                Text(
                  'Choose Level',
                  style: AppTheme.kText(
                    size: 11,
                    weight: FontWeight.w500,
                    color: AppTheme.textSecondary,
                  ).copyWith(height: 1.2),
                ),
              ],
            ),
          ),
          Semantics(
            label: '$xp XP',
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: AppTheme.accentYellow,
                borderRadius: BorderRadius.circular(20),
                boxShadow: const [
                  BoxShadow(
                    color: AppTheme.accentYellowDark,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.star_rounded, size: 18, color: AppTheme.ink),
                  const SizedBox(width: 5),
                  Text(
                    '$xp',
                    style: AppTheme.kText(
                      size: 15,
                      weight: FontWeight.w800,
                      color: AppTheme.ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DifficultyCard extends StatelessWidget {
  const _DifficultyCard({
    required this.style,
    required this.stars,
    required this.locked,
    required this.onTap,
  });

  final _DifficultyStyle style;
  final int stars;
  final bool locked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: style.border, width: 2),
        boxShadow: [
          BoxShadow(color: style.edge, offset: const Offset(0, 6)),
          BoxShadow(
            color: style.edge.withValues(alpha: 0.25),
            blurRadius: 18,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: style.iconFill,
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: Color.lerp(style.iconFill, Colors.black, 0.18)!,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(
              locked ? Icons.lock_rounded : style.icon,
              size: 30,
              color: style.iconInk,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      style.title,
                      style: AppTheme.kText(
                        size: 19,
                        weight: FontWeight.w800,
                        color: AppTheme.ink,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: style.chipFill,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        style.label,
                        style: AppTheme.kText(
                          size: 11,
                          weight: FontWeight.w700,
                          color: style.chipInk,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  style.subtitle,
                  style: AppTheme.kText(
                    size: 12,
                    weight: FontWeight.w500,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < 3; i++)
                      Icon(
                        Icons.star_rounded,
                        size: 20,
                        color: i < stars
                            ? AppTheme.accentYellow
                            : const Color(0xFFD9E2EA),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: locked ? const Color(0xFFD9E2EA) : style.playFill,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: locked ? const Color(0xFFB8C4CE) : style.playEdge,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(
              locked ? Icons.lock_rounded : Icons.play_arrow_rounded,
              size: 28,
              color: locked ? AppTheme.textSecondary : style.playInk,
            ),
          ),
        ],
      ),
    );

    return Semantics(
      button: true,
      label: '${style.label} difficulty, $stars of 3 stars',
      child: GestureDetector(
        onTap: onTap,
        child: Opacity(opacity: locked ? 0.6 : 1, child: card),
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
