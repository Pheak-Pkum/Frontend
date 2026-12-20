import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../providers/auth_provider.dart';
import '../../../providers/game_provider.dart';
import '../../../providers/progress_provider.dart';
import '../../../services/game_service.dart';
import '../../levels/domain/game_level.dart';
import '../../progress/presentation/level_launcher.dart';
import '../../progress/presentation/widgets/content_width.dart';
import '../../progress/presentation/widgets/leaderboard_widgets.dart';
import '../../progress/presentation/widgets/motion.dart';
import '../../progress/presentation/widgets/progress_styles.dart';
import '../domain/home_level.dart';
import 'widgets/home_cards.dart';
import 'widgets/home_hero.dart';
import 'widgets/home_stats_row.dart';
import 'widgets/level_journey.dart';
import 'widgets/next_level_card.dart';

/// Loads the Khmer dictionary for the word of the day.
typedef WordsLoader = Future<List<WordEntry>> Function();

/// The Home tab: greeting and tier, quick stats, the level to play next, the
/// whole level journey, a word of the day and the player's rank.
class HomeDashboard extends StatefulWidget {
  const HomeDashboard({
    super.key,
    required this.onOpenLevels,
    required this.onOpenRanking,
    required this.onOpenProfile,
    this.wordsLoader,
    this.clock,
  });

  /// Switch to the Levels, Ranking and Profile tabs.
  final VoidCallback onOpenLevels;
  final VoidCallback onOpenRanking;
  final VoidCallback onOpenProfile;

  /// Defaults to the dictionary API.
  final WordsLoader? wordsLoader;

  /// "Now", for the greeting and the word of the day. Defaults to the clock.
  final DateTime Function()? clock;

  @override
  State<HomeDashboard> createState() => _HomeDashboardState();
}

class _HomeDashboardState extends State<HomeDashboard> {
  /// How far the stats row reaches up into the header.
  static const double _overlap = 36;

  WordEntry? _word;

  DateTime _now() => (widget.clock ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    unawaited(_loadWord());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final signedIn = context.read<AuthProvider>().isAuthenticated;
      unawaited(
        context.read<ProgressProvider>().loadLeaderboard(signedIn: signedIn),
      );
    });
  }

  Future<void> _loadWord() async {
    try {
      final words = await (widget.wordsLoader ?? _fetchWords)();
      if (!mounted || words.isEmpty) return;
      final now = _now();
      final day = DateTime.utc(
        now.year,
        now.month,
        now.day,
      ).difference(DateTime.utc(now.year)).inDays;
      setState(() => _word = words[day % words.length]);
    } catch (_) {
      // The word of the day is a bonus: without the dictionary it stays hidden.
    }
  }

  static Future<List<WordEntry>> _fetchWords() async {
    final service = GameService();
    try {
      return await service.getWords();
    } finally {
      service.close();
    }
  }

  Future<void> _refresh() async {
    final signedIn = context.read<AuthProvider>().isAuthenticated;
    final game = context.read<GameProvider>();
    final progress = context.read<ProgressProvider>();
    await Future.wait([
      game.loadLevels(),
      if (signedIn) game.loadStats(),
      if (signedIn) progress.loadProgress(),
      progress.loadLeaderboard(signedIn: signedIn),
      if (_word == null) _loadWord(),
    ]);
  }

  void _signIn() {
    Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
  }

  void _openLevel(List<HomeLevel> levels, HomeLevel level) {
    if (!level.isUnlocked) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Complete Level ${level.number - 1} first to unlock!',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      return;
    }
    unawaited(
      playLevel(context, [for (final item in levels) item.level], level.index),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final game = context.watch<GameProvider>();
    final progress = context.watch<ProgressProvider>();
    final signedIn = auth.isAuthenticated;
    final stats = signedIn ? game.stats : null;
    final levels = HomeLevel.combine(
      game.levels,
      signedIn ? progress.progressFor : null,
    );
    final next = HomeLevel.nextOf(levels);
    final allCleared =
        levels.isNotEmpty && levels.every((level) => level.isCompleted);
    final word = _word;
    final (rankTitle, rankSubtitle) = _rankText(signedIn, progress);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: RefreshIndicator(
        onRefresh: _refresh,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              HomeHero(
                name: auth.user?.username ?? 'Player',
                signedIn: signedIn,
                xp: stats?.totalXP ?? 0,
                greeting: greetingFor(_now()),
                rank: signedIn ? progress.myRank?.rank : null,
                bottomSpace: signedIn ? _overlap + 24 : 28,
                onSignIn: _signIn,
                onOpenProfile: widget.onOpenProfile,
                onOpenRanking: widget.onOpenRanking,
              ),
              // The first card overlaps the bottom edge of the header.
              Transform.translate(
                offset: Offset(0, signedIn ? -_overlap : 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ContentWidth(
                      key: const ValueKey('top'),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (signedIn) ...[
                            _Section(
                              id: 'stats',
                              delay: 0,
                              child: HomeStatsRow(
                                gamesPlayed: stats?.gamesPlayed ?? 0,
                                bestScore: stats?.bestScore ?? 0,
                                stars: progress.totalStars,
                                maxStars: progress.maxStars,
                              ),
                            ),
                            const SizedBox(height: 20),
                          ] else
                            const SizedBox(height: 22),
                          _Section(
                            id: 'next',
                            delay: 80,
                            child: next == null
                                ? LevelsPlaceholderCard(
                                    isLoading:
                                        game.isLoading || game.error == null,
                                    onRetry: game.loadLevels,
                                  )
                                : NextLevelCard(
                                    level: next,
                                    label: _nextLabel(next, allCleared),
                                    onPlay: () => _openLevel(levels, next),
                                  ),
                          ),
                        ],
                      ),
                    ),
                    if (levels.isNotEmpty) ...[
                      const SizedBox(height: 26),
                      ContentWidth(
                        key: const ValueKey('journey-title'),
                        child: HomeSectionHeader(
                          title: 'Your journey',
                          action: 'See all',
                          onAction: widget.onOpenLevels,
                        ),
                      ),
                      // Full width, so on a wide window the cards run to the
                      // edge instead of being cut off at the content column.
                      _Section(
                        id: 'journey',
                        delay: 160,
                        padded: false,
                        child: LayoutBuilder(
                          builder: (context, constraints) => LevelJourney(
                            levels: levels,
                            currentIndex: allCleared ? null : next?.index,
                            onTap: (level) => _openLevel(levels, level),
                            sidePadding: math.max(
                              20.0,
                              (constraints.maxWidth - ContentWidth.pageWidth) /
                                      2 +
                                  20,
                            ),
                          ),
                        ),
                      ),
                    ] else
                      const SizedBox(height: 16),
                    ContentWidth(
                      key: const ValueKey('more'),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (word != null) ...[
                            _Section(
                              id: 'word',
                              delay: 240,
                              child: WordOfTheDayCard(word: word),
                            ),
                            const SizedBox(height: 14),
                          ],
                          _Section(
                            id: 'rank',
                            delay: 300,
                            child: RankTeaserCard(
                              title: rankTitle,
                              subtitle: rankSubtitle,
                              onTap: widget.onOpenRanking,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: signedIn ? 0 : 32),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _nextLabel(HomeLevel next, bool allCleared) {
    if (allCleared) return 'REPLAY';
    if (!next.hasPlayed && next.index == 0) return 'START';
    return 'UP NEXT';
  }

  static (String, String) _rankText(bool signedIn, ProgressProvider progress) {
    if (!signedIn) return ('Leaderboard', "See who's on top");
    final rank = progress.myRank;
    if (rank == null) return ('Leaderboard', 'See where you stand');
    final place = rank.rank;
    if (place == null) {
      return ('Not ranked yet', 'Finish a level to join the leaderboard');
    }
    final players = rank.totalPlayers;
    return (
      "You're #$place of $players ${players == 1 ? 'player' : 'players'}",
      '${formatNumber(rank.score)} pts · ${rankNudge(rank, progress.leaderboard)}',
    );
  }
}

/// One block of the page. Keyed, so blocks that appear later (such as the
/// word of the day) slide in on their own without replaying the others.
class _Section extends StatelessWidget {
  _Section({
    required String id,
    required this.delay,
    required this.child,
    this.padded = true,
  }) : super(key: ValueKey(id));

  /// Milliseconds before this block slides in.
  final int delay;
  final Widget child;
  final bool padded;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: padded ? 20 : 0),
      child: FadeSlideIn(
        delay: Duration(milliseconds: delay),
        child: child,
      ),
    );
  }
}
