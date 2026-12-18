import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/loading_state.dart';
import '../../../../models/game_models.dart';
import '../../domain/progress_models.dart';
import 'crown.dart';
import 'motion.dart';
import 'player_avatar.dart';
import 'progress_styles.dart';
import 'tip_row.dart';

/// A short line that tells the player how to move up the board, such as
/// "351 pts to pass sokha". Used on the leaderboard and on Home.
String rankNudge(MyRank rank, List<LeaderboardEntry> board) {
  final place = rank.rank;
  if (place == null) return 'Finish a level to get ranked';
  if (place == 1) return "You're in the lead. Keep it up!";
  for (final entry in board) {
    if (entry.rank == place - 1) {
      final gap = entry.score - rank.score + 1;
      if (gap > 0) {
        return '${formatNumber(gap)} ${gap == 1 ? 'pt' : 'pts'} to pass ${entry.username}';
      }
    }
  }
  return 'Beat your best scores to climb higher';
}

/// The top three on pillars, winner in the middle. Places nobody holds yet are
/// shown as open spots rather than left blank.
class LeaderboardPodium extends StatelessWidget {
  const LeaderboardPodium({
    super.key,
    required this.entries,
    required this.myUserId,
  });

  /// The first (up to) three entries of the board.
  final List<LeaderboardEntry> entries;
  final int? myUserId;

  @override
  Widget build(BuildContext context) {
    LeaderboardEntry? at(int index) =>
        index < entries.length ? entries[index] : null;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: _PodiumSpot(entry: at(1), place: 2, myUserId: myUserId),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _PodiumSpot(entry: at(0), place: 1, myUserId: myUserId),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _PodiumSpot(entry: at(2), place: 3, myUserId: myUserId),
        ),
      ],
    );
  }
}

class _PodiumSpot extends StatelessWidget {
  const _PodiumSpot({
    required this.entry,
    required this.place,
    required this.myUserId,
  });

  final LeaderboardEntry? entry;
  final int place;
  final int? myUserId;

  @override
  Widget build(BuildContext context) {
    final medal = MedalColors.forPlace(place);
    final player = entry;
    final isMe = player != null && player.userId == myUserId;
    final avatarSize = place == 1 ? 76.0 : 60.0;
    final pillarHeight = switch (place) {
      1 => 104.0,
      2 => 80.0,
      _ => 62.0,
    };
    final delay = Duration(milliseconds: (place - 1) * 140);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (place == 1) ...[const Crown(width: 34), const SizedBox(height: 2)],
        _PopIn(
          delay: delay,
          child: player == null
              ? _OpenSpotAvatar(size: avatarSize)
              : PlayerAvatar(
                  name: player.username,
                  size: avatarSize,
                  ringColor: medal.ring,
                  solid: true,
                ),
        ),
        const SizedBox(height: 10),
        Text(
          player == null
              ? 'Open spot'
              : isMe
              ? '${player.username} (You)'
              : player.username,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: khmerText(
            14,
            weight: FontWeight.w800,
            color: Colors.white.withValues(alpha: player == null ? 0.7 : 1),
          ),
        ),
        const SizedBox(height: 5),
        if (player != null)
          _PointsPill(label: '${formatNumber(player.score)} pts')
        else
          const SizedBox(height: 22),
        const SizedBox(height: 12),
        _Pillar(
          height: pillarHeight,
          place: place,
          medal: medal,
          empty: player == null,
          delay: delay,
        ),
      ],
    );
  }
}

/// Scales its child up with a little bounce, once.
class _PopIn extends StatelessWidget {
  const _PopIn({required this.child, required this.delay});

  final Widget child;
  final Duration delay;

  @override
  Widget build(BuildContext context) {
    const length = Duration(milliseconds: 650);
    final total = delay + length;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: total,
      curve: Interval(
        delay.inMicroseconds / total.inMicroseconds,
        1,
        curve: Curves.elasticOut,
      ),
      builder: (context, t, child) =>
          Transform.scale(scale: 0.4 + 0.6 * t, child: child),
      child: child,
    );
  }
}

class _OpenSpotAvatar extends StatelessWidget {
  const _OpenSpotAvatar({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: 0.10),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.45),
          width: 2,
        ),
      ),
      child: Icon(
        Icons.person_add_alt_1_rounded,
        size: size * 0.42,
        color: Colors.white.withValues(alpha: 0.75),
      ),
    );
  }
}

class _PointsPill extends StatelessWidget {
  const _PointsPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        maxLines: 1,
        style: khmerText(12, weight: FontWeight.w800, color: Colors.white),
      ),
    );
  }
}

/// A podium pillar that rises when the board appears.
class _Pillar extends StatelessWidget {
  const _Pillar({
    required this.height,
    required this.place,
    required this.medal,
    required this.empty,
    required this.delay,
  });

  final double height;
  final int place;
  final MedalColors medal;
  final bool empty;
  final Duration delay;

  @override
  Widget build(BuildContext context) {
    const length = Duration(milliseconds: 700);
    final total = delay + length;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: total,
      curve: Interval(
        delay.inMicroseconds / total.inMicroseconds,
        1,
        curve: Curves.easeOutBack,
      ),
      // A Stack, not a Column: while the pillar is still shorter than its cap
      // a Column would report an overflow.
      builder: (context, t, _) => ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
        child: SizedBox(
          height: height * t.clamp(0.0, 1.2),
          width: double.infinity,
          child: Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.white.withValues(alpha: empty ? 0.10 : 0.28),
                        Colors.white.withValues(alpha: empty ? 0.03 : 0.08),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 4,
                child: ColoredBox(
                  color: empty
                      ? Colors.white.withValues(alpha: 0.25)
                      : medal.ring,
                ),
              ),
              Align(
                alignment: const Alignment(0, -0.35),
                child: Opacity(
                  opacity: t.clamp(0.0, 1.0),
                  child: Text(
                    '$place',
                    style: khmerText(
                      place == 1 ? 34 : 28,
                      weight: FontWeight.w900,
                      color: Colors.white.withValues(alpha: empty ? 0.45 : 1),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One player below the podium.
class LeaderboardRow extends StatelessWidget {
  const LeaderboardRow({
    super.key,
    required this.entry,
    required this.isMe,
    this.index = 0,
  });

  final LeaderboardEntry entry;
  final bool isMe;

  /// Position in the list, used to stagger the entrance animation.
  final int index;

  @override
  Widget build(BuildContext context) {
    final tier = PlayerTier.progressFor(entry.xp).tier.name;

    return FadeSlideIn(
      delay: Duration(milliseconds: 60 * index.clamp(0, 8)),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.fromLTRB(12, 12, 16, 12),
        decoration: isMe
            ? BoxDecoration(
                color: AppTheme.primaryLight,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppTheme.primary, width: 1.5),
              )
            : floatingCard(radius: 18),
        child: Row(
          children: [
            SizedBox(
              width: 30,
              child: Text(
                '${entry.rank}',
                textAlign: TextAlign.center,
                style: khmerText(
                  16,
                  weight: FontWeight.w800,
                  color: isMe ? AppTheme.primary : AppTheme.textSecondary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            PlayerAvatar(name: entry.username, size: 42),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isMe ? '${entry.username} (You)' : entry.username,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: khmerText(15, weight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$tier · ${formatNumber(entry.xp)} XP',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: khmerText(12, color: AppTheme.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  formatNumber(entry.score),
                  style: khmerText(17, weight: FontWeight.w800),
                ),
                Text(
                  'pts',
                  style: khmerText(11, color: AppTheme.textSecondary),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Pinned under the list so a signed-in player always sees their own position,
/// with a nudge towards the next place.
class YourRankBar extends StatelessWidget {
  const YourRankBar({super.key, required this.rank, this.nudge});

  final MyRank rank;

  /// "351 pts to pass sokha", "You're in the lead. Keep it up!" and so on.
  final String? nudge;

  @override
  Widget build(BuildContext context) {
    final leading = rank.rank == 1;
    final message = nudge;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 14),
      padding: const EdgeInsets.fromLTRB(14, 12, 18, 12),
      decoration: BoxDecoration(
        gradient: brandGradient,
        borderRadius: BorderRadius.circular(22),
        boxShadow: softShadow(
          color: AppTheme.primary,
          opacity: 0.35,
          blur: 20,
          y: 8,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Text(
                      '#${rank.rank}',
                      style: khmerText(
                        16,
                        weight: FontWeight.w900,
                        color: AppTheme.primary,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Your position',
                      style: khmerText(
                        15,
                        weight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      'of ${rank.totalPlayers} ${rank.totalPlayers == 1 ? 'player' : 'players'}',
                      style: khmerText(
                        12,
                        color: Colors.white.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '${formatNumber(rank.score)} pts',
                style: khmerText(
                  17,
                  weight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          if (message != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    leading
                        ? Icons.emoji_events_rounded
                        : Icons.trending_up_rounded,
                    size: 16,
                    color: const Color(0xFFFFD66B),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      message,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: khmerText(
                        12.5,
                        weight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Invites guests to sign in so their games count.
class LeaderboardGuestBanner extends StatelessWidget {
  const LeaderboardGuestBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      decoration: floatingCard(radius: 20),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: const BoxDecoration(
              color: AppTheme.primaryLight,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.lock_open_rounded,
              color: AppTheme.primary,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Sign in to save your scores and see your own rank.',
              style: khmerText(13.5, weight: FontWeight.w600, height: 1.35),
            ),
          ),
          TextButton(
            onPressed: () =>
                Navigator.of(context)
                    .pushNamedAndRemoveUntil('/login', (_) => false),
            child: Text(
              'Sign in',
              style: khmerText(
                14,
                weight: FontWeight.w800,
                color: AppTheme.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Shown under the podium while there are not more than three players.
class LeaderboardOpenSpotsCard extends StatelessWidget {
  const LeaderboardOpenSpotsCard({super.key, required this.playerCount});

  final int playerCount;

  @override
  Widget build(BuildContext context) {
    final soFar = playerCount == 1
        ? 'Only 1 player is on the board so far.'
        : '$playerCount players are on the board so far.';

    return FadeSlideIn(
      delay: const Duration(milliseconds: 250),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: floatingCard(radius: 20),
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: const BoxDecoration(
                gradient: brandGradient,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.group_add_rounded,
                color: Colors.white,
                size: 26,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'The race is just starting',
                    style: khmerText(15.5, weight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$soFar Ranks 4 and up appear here as more players finish levels.',
                    style: khmerText(
                      13,
                      color: AppTheme.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// How points are earned, so a short board still tells players how to climb.
class LeaderboardTipsCard extends StatelessWidget {
  const LeaderboardTipsCard({super.key});

  @override
  Widget build(BuildContext context) {
    return FadeSlideIn(
      delay: const Duration(milliseconds: 350),
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
        decoration: floatingCard(radius: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'How to climb',
              style: khmerText(15.5, weight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            const TipRow(
              icon: Icons.stacked_bar_chart_rounded,
              color: AppTheme.primary,
              text: 'Your best score on every level is added up.',
            ),
            const TipRow(
              icon: Icons.timer_rounded,
              color: Color(0xFFF59E0B),
              text: 'Clear the board fast: each second left adds 5 points.',
            ),
            const TipRow(
              icon: Icons.replay_rounded,
              color: AppTheme.success,
              text: 'Replay any level to beat your best.',
            ),
          ],
        ),
      ),
    );
  }
}

/// Nobody has a score yet.
class LeaderboardEmpty extends StatelessWidget {
  const LeaderboardEmpty({super.key});

  @override
  Widget build(BuildContext context) {
    return const EmptyState(
      icon: Icons.emoji_events_rounded,
      title: 'No scores yet',
      message: 'Finish a level to be the first on the board.',
    );
  }
}
