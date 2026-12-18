import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../progress/domain/progress_models.dart';
import '../../../progress/presentation/widgets/content_width.dart';
import '../../../progress/presentation/widgets/gradient_header.dart';
import '../../../progress/presentation/widgets/motion.dart';
import '../../../progress/presentation/widgets/player_avatar.dart';
import '../../../progress/presentation/widgets/progress_styles.dart';
import '../../../progress/presentation/widgets/tier_badge.dart';

/// "Good morning", "Good afternoon" or "Good evening".
String greetingFor(DateTime time) {
  if (time.hour < 12) return 'Good morning';
  if (time.hour < 18) return 'Good afternoon';
  return 'Good evening';
}

/// The top of Home: brand, greeting, and the player's tier and XP (or a
/// sign-in invitation for guests) on the brand gradient.
class HomeHero extends StatelessWidget {
  const HomeHero({
    super.key,
    required this.name,
    required this.signedIn,
    required this.xp,
    required this.greeting,
    required this.onSignIn,
    required this.onOpenProfile,
    required this.onOpenRanking,
    this.rank,
    this.bottomSpace = 24,
  });

  final String name;
  final bool signedIn;
  final int xp;
  final String greeting;

  /// The player's leaderboard place, when they have one.
  final int? rank;

  /// Space under the content, for cards that overlap the header's edge.
  final double bottomSpace;
  final VoidCallback onSignIn;
  final VoidCallback onOpenProfile;
  final VoidCallback onOpenRanking;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final place = rank;

    return GradientHeader(
      watermark: 'ក ខ គ',
      child: ContentWidth(
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, top + 16, 20, bottomSpace),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const _BrandMark(),
                  const Spacer(),
                  if (signedIn && place != null) ...[
                    _RankChip(rank: place, onTap: onOpenRanking),
                    const SizedBox(width: 10),
                  ],
                  if (signedIn)
                    _AvatarButton(name: name, onTap: onOpenProfile)
                  else
                    const _GuestChip(),
                ],
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  const Icon(
                    Icons.waving_hand_rounded,
                    size: 18,
                    color: Color(0xFFFFD66B),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'សួស្តី · $greeting',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: khmerText(
                        14,
                        weight: FontWeight.w600,
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                signedIn ? name : 'Welcome, Guest',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: khmerText(
                  28,
                  weight: FontWeight.w800,
                  color: Colors.white,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 18),
              if (signedIn)
                _TierPanel(xp: xp)
              else
                _GuestPanel(onSignIn: onSignIn),
            ],
          ),
        ),
      ),
    );
  }
}

/// The app's Khmer name in a frosted tile, always scaled to fit.
class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Pheak Pkum',
      child: Container(
        width: 48,
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
        ),
        child: FittedBox(
          child: ExcludeSemantics(
            child: Text(
              'ពាក្យផ្គុំ',
              style: khmerText(
                16,
                weight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RankChip extends StatelessWidget {
  const _RankChip({required this.rank, required this.onTap});

  final int rank;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.emoji_events_rounded,
                size: 16,
                color: Color(0xFFFFD66B),
              ),
              const SizedBox(width: 6),
              Text(
                '#$rank',
                style: khmerText(
                  13,
                  weight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AvatarButton extends StatelessWidget {
  const _AvatarButton({required this.name, required this.onTap});

  final String name;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Open profile',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.7),
              width: 2,
            ),
          ),
          child: PlayerAvatar(name: name, size: 38, solid: true),
        ),
      ),
    );
  }
}

class _GuestChip extends StatelessWidget {
  const _GuestChip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        'Guest',
        style: khmerText(13, weight: FontWeight.w700, color: Colors.white),
      ),
    );
  }
}

/// Tier badge, XP and a bar towards the next tier, on frosted glass.
class _TierPanel extends StatelessWidget {
  const _TierPanel({required this.xp});

  final int xp;

  @override
  Widget build(BuildContext context) {
    final tier = PlayerTier.progressFor(xp);
    final next = tier.next;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: Row(
        children: [
          const TierBadge(),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        tier.tier.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: khmerText(
                          18,
                          weight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    CountUpText(
                      value: tier.xp,
                      suffix: ' XP',
                      style: khmerText(
                        13,
                        weight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                AnimatedBar(
                  value: tier.fraction,
                  color: const Color(0xFFFFD66B),
                  trackColor: Colors.white.withValues(alpha: 0.22),
                ),
                const SizedBox(height: 6),
                Text(
                  next == null
                      ? 'Top tier reached'
                      : '${formatNumber(tier.xpToNext)} XP to ${next.name}',
                  style: khmerText(
                    12,
                    color: Colors.white.withValues(alpha: 0.82),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GuestPanel extends StatelessWidget {
  const _GuestPanel({required this.onSignIn});

  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Play as a guest, or sign in to save your progress, earn XP and climb the leaderboard.',
          style: khmerText(
            14,
            color: Colors.white.withValues(alpha: 0.88),
            height: 1.45,
          ),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: onSignIn,
          style: FilledButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: AppTheme.primary,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
            shape: const StadiumBorder(),
          ),
          icon: const Icon(Icons.login_rounded, size: 20),
          label: Text(
            'Sign in',
            style: khmerText(
              15,
              weight: FontWeight.w800,
              color: AppTheme.primary,
            ),
          ),
        ),
      ],
    );
  }
}
