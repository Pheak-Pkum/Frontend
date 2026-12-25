import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../providers/auth_provider.dart';
import '../../../providers/game_provider.dart';
import '../../../providers/progress_provider.dart';
import '../../progress/presentation/level_launcher.dart';
import '../../progress/presentation/widgets/content_width.dart';
import '../../progress/presentation/widgets/leaderboard_widgets.dart';
import '../../progress/presentation/widgets/motion.dart';
import '../../progress/presentation/widgets/progress_styles.dart';
import '../../../core/widgets/bilingual_text.dart';
import '../domain/home_ad.dart';
import '../domain/home_level.dart';
import 'home_text.dart';
import 'widgets/ad_carousel.dart';
import 'widgets/home_cards.dart';
import 'widgets/home_hero.dart';
import 'widgets/home_stats_row.dart';
import 'widgets/level_journey.dart';
import 'widgets/next_level_card.dart';

/// The Home tab: greeting and tier, quick stats, the level to play next, the
/// whole level journey, a word of the day and the player's rank.
class HomeDashboard extends StatefulWidget {
  const HomeDashboard({
    super.key,
    required this.onOpenLevels,
    required this.onOpenRanking,
    required this.onOpenProfile,
    this.clock,
    this.adsLoader,
    this.onAdTap,
  });

  /// Switch to the Levels, Ranking and Profile tabs.
  final VoidCallback onOpenLevels;
  final VoidCallback onOpenRanking;
  final VoidCallback onOpenProfile;

  /// Loads the promotions for the banner (an ads API or admin CMS). Without
  /// one, the app's own promotions are shown.
  final AdsLoader? adsLoader;

  /// Called when an ad is tapped, after which nothing else happens. Without
  /// it, an ad's in-app [HomeAd.action] is followed.
  final ValueChanged<HomeAd>? onAdTap;

  /// "Now", for the greeting and the word of the day. Defaults to the clock.
  final DateTime Function()? clock;

  @override
  State<HomeDashboard> createState() => _HomeDashboardState();
}

class _HomeDashboardState extends State<HomeDashboard> {
  /// How far the stats row reaches up into the header.
  static const double _overlap = 36;

  /// Promotions from [HomeDashboard.adsLoader], once they arrive.
  List<HomeAd>? _loadedAds;

  DateTime _now() => (widget.clock ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    unawaited(_loadAds());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final signedIn = context.read<AuthProvider>().isAuthenticated;
      unawaited(
        context.read<ProgressProvider>().loadLeaderboard(signedIn: signedIn),
      );
    });
  }

  Future<void> _loadAds() async {
    final loader = widget.adsLoader;
    if (loader == null) return;
    try {
      final ads = await loader();
      if (mounted) setState(() => _loadedAds = ads);
    } catch (_) {
      // Ads are optional: without them the banner shows the app's own ones.
    }
  }

  void _openAd(HomeAd ad) {
    final custom = widget.onAdTap;
    if (custom != null) return custom(ad);
    switch (ad.action) {
      case HomeAdAction.signIn:
        _signIn();
      case HomeAdAction.openLevels:
        widget.onOpenLevels();
      case HomeAdAction.openRanking:
        widget.onOpenRanking();
      case HomeAdAction.openProfile:
        widget.onOpenProfile();
      case HomeAdAction.none:
        break;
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
            content: BilingualText(
              khmer: HomeText.unlockFirst(level.number - 1),
              english: 'Complete Level ${level.number - 1} first to unlock!',
              khmerSize: 14,
              englishSize: 12.5,
              color: Colors.white,
              khmerMaxLines: 2,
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
    final rank = _rankText(signedIn, progress);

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
                greetingKm: HomeText.greeting(_now()),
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
                            id: 'ads',
                            delay: 40,
                            child: AdCarousel(
                              ads:
                                  _loadedAds ??
                                  HomeAd.house(signedIn: signedIn),
                              onTap: _openAd,
                            ),
                          ),
                          const SizedBox(height: 16),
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
                          khmerTitle: HomeText.yourJourney,
                          icon: Icons.route_rounded,
                          action: 'See all',
                          khmerAction: HomeText.seeAll,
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
                          _Section(
                            id: 'rank',
                            delay: 300,
                            child: RankTeaserCard(
                              title: rank.title,
                              subtitle: rank.subtitle,
                              titleKm: rank.titleKm,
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

  static _RankText _rankText(bool signedIn, ProgressProvider progress) {
    if (!signedIn) {
      return const _RankText(
        title: 'Leaderboard',
        subtitle: "See who's on top",
        titleKm: HomeText.leaderboard,
      );
    }
    final rank = progress.myRank;
    if (rank == null) {
      return const _RankText(
        title: 'Leaderboard',
        subtitle: 'See where you stand',
        titleKm: HomeText.leaderboard,
      );
    }
    final place = rank.rank;
    if (place == null) {
      return const _RankText(
        title: 'Not ranked yet',
        subtitle: 'Finish a level to join the leaderboard',
        titleKm: HomeText.notRankedYet,
      );
    }
    final players = rank.totalPlayers;
    return _RankText(
      title:
          "You're #$place of $players ${players == 1 ? 'player' : 'players'}",
      subtitle:
          '${formatNumber(rank.score)} pts · ${rankNudge(rank, progress.leaderboard)}',
      titleKm: HomeText.yourPlace(place, players),
    );
  }
}

/// The leaderboard card's text: a bilingual title and a short English line.
class _RankText {
  const _RankText({
    required this.title,
    required this.subtitle,
    required this.titleKm,
  });

  final String title;
  final String subtitle;
  final String titleKm;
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
