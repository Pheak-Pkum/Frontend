import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/bilingual_text.dart';
import '../../../progress/domain/progress_models.dart';
import '../../../progress/presentation/widgets/content_width.dart';
import '../../../progress/presentation/widgets/motion.dart';
import '../../../progress/presentation/widgets/player_avatar.dart';
import '../../../progress/presentation/widgets/progress_styles.dart';
import '../../../progress/presentation/widgets/tier_badge.dart';
import '../home_text.dart';
import 'effects.dart';
import 'hero_backdrop.dart';
import 'word_tiles.dart';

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
    required this.greetingKm,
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

  /// [greeting] in Khmer, shown above it.
  final String greetingKm;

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

    return HeroBackdrop(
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
              const SizedBox(height: 18),
              LayoutBuilder(
                builder: (context, constraints) {
                  // The matching tiles sit beside the greeting, so only show
                  // them when there is room and the text is never covered.
                  final showTiles = constraints.maxWidth >= 330;
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _Greeting(
                          name: name,
                          signedIn: signedIn,
                          greeting: greeting,
                          greetingKm: greetingKm,
                        ),
                      ),
                      if (showTiles) ...[
                        const SizedBox(width: 12),
                        const Padding(
                          padding: EdgeInsets.only(top: 10),
                          child: FadeSlideIn(
                            delay: Duration(milliseconds: 200),
                            child: WordMatchPair(khmer: 'ឆ្មា', english: 'Cat'),
                          ),
                        ),
                      ],
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),
              FadeSlideIn(
                delay: const Duration(milliseconds: 160),
                child: signedIn
                    ? _TierPanel(xp: xp)
                    : _GuestPanel(onSignIn: onSignIn),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A short Khmer greeting, then "Welcome, …" with its Khmer above it.
class _Greeting extends StatelessWidget {
  const _Greeting({
    required this.name,
    required this.signedIn,
    required this.greeting,
    required this.greetingKm,
  });

  final String name;
  final bool signedIn;
  final String greeting;
  final String greetingKm;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // One short Khmer line (the English is kept for screen readers), so
        // the welcome below it stays the only bilingual pair up here.
        if (signedIn) ...[
          FadeSlideIn(
            child: Semantics(
              label: greeting,
              child: Row(
                children: [
                  const Icon(
                    Icons.waving_hand_rounded,
                    size: 18,
                    color: AppTheme.accentOrange,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: ExcludeSemantics(
                      child: Text(
                        greetingKm,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: khmerText(
                          14,
                          weight: FontWeight.w700,
                          color: AppTheme.primary,
                          height: 1.55,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
        FadeSlideIn(
          delay: const Duration(milliseconds: 90),
          child: BilingualText(
            showEnglish: !signedIn,
            khmer: signedIn
                ? HomeText.welcomeBack(name)
                : HomeText.guestWelcome,
            english: signedIn ? 'Welcome back, $name' : 'Welcome, Guest',
            khmerSize: 28,
            englishSize: 18,
            color: AppTheme.ink,
            englishColor: AppTheme.primary,
            englishWeight: FontWeight.w600,
          ),
        ),
      ],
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
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          boxShadow: const [
            BoxShadow(color: Color(0xFFA9D3F0), offset: Offset(0, 3)),
          ],
        ),
        child: FittedBox(
          child: ExcludeSemantics(
            child: Text(
              'ពាក្យផ្គុំ',
              style: khmerText(
                16,
                weight: FontWeight.w800,
                color: AppTheme.primary,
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
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [
              BoxShadow(color: Color(0xFFA9D3F0), offset: Offset(0, 3)),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.emoji_events_rounded,
                size: 16,
                color: AppTheme.accentOrange,
              ),
              const SizedBox(width: 6),
              Text(
                '#$rank',
                style: khmerText(
                  13,
                  weight: FontWeight.w800,
                  color: AppTheme.ink,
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
            border: Border.all(color: Colors.white, width: 3),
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
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(color: Color(0xFFA9D3F0), offset: Offset(0, 3)),
        ],
      ),
      child: Semantics(
        label: 'Guest',
        child: ExcludeSemantics(
          child: Text(
            HomeText.guest,
            maxLines: 1,
            style: khmerText(
              13,
              weight: FontWeight.w800,
              color: AppTheme.primary,
            ),
          ),
        ),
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
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(color: Color(0xFFA9D3F0), offset: Offset(0, 5)),
          BoxShadow(
            color: Color(0x2638B6FF),
            blurRadius: 22,
            offset: Offset(0, 12),
          ),
        ],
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
                      child: BilingualText(
                        showEnglish: false,
                        khmer: HomeText.tier(tier.tier.name),
                        english: tier.tier.name,
                        khmerSize: 17,
                        englishSize: 13,
                        color: AppTheme.ink,
                        englishColor: AppTheme.textSecondary,
                        khmerMaxLines: 1,
                        englishMaxLines: 1,
                      ),
                    ),
                    CountUpText(
                      value: tier.xp,
                      suffix: ' XP',
                      style: khmerText(
                        13,
                        weight: FontWeight.w800,
                        color: AppTheme.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                AnimatedBar(
                  value: tier.fraction,
                  color: AppTheme.accentOrange,
                  trackColor: AppTheme.primaryLight,
                ),
                const SizedBox(height: 6),
                BilingualText(
                  showEnglish: false,
                  khmer: next == null
                      ? HomeText.topTier
                      : HomeText.xpToNext(tier.xpToNext, next.name),
                  english: next == null
                      ? 'Top tier reached'
                      : '${formatNumber(tier.xpToNext)} XP to ${next.name}',
                  khmerSize: 12,
                  englishSize: 11,
                  khmerWeight: FontWeight.w600,
                  color: AppTheme.textSecondary,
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
    // A frosted card holds the invitation and a bright yellow button, which
    // stands out on the purple far better than a white one.
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(color: Color(0xFFA9D3F0), offset: Offset(0, 5)),
          BoxShadow(
            color: Color(0x2638B6FF),
            blurRadius: 22,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: Color(0xFFFFCA28),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.emoji_events_rounded,
                  size: 22,
                  color: Color(0xFF5A3E00),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Semantics(
                  label: 'Play as a guest, or sign in to save your progress.',
                  child: ExcludeSemantics(
                    child: Text(
                      HomeText.guestIntro,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: khmerText(
                        14,
                        weight: FontWeight.w700,
                        color: AppTheme.ink,
                        height: 1.6,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Pressable(
            child: PulseGlow(
              color: const Color(0xFFFFCA28),
              borderRadius: BorderRadius.circular(40),
              blur: 22,
              child: FilledButton.icon(
                onPressed: onSignIn,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFFFCA28),
                  foregroundColor: AppTheme.ink,
                  elevation: 0,
                  shadowColor: Colors.transparent,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: const StadiumBorder(),
                ),
                icon: const Icon(Icons.login_rounded, size: 22),
                label: Semantics(
                  label: 'Sign in',
                  child: ExcludeSemantics(
                    child: Text(
                      HomeText.signIn,
                      maxLines: 1,
                      style: khmerText(
                        17,
                        weight: FontWeight.w800,
                        color: AppTheme.ink,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
