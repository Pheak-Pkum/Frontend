import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/progress_models.dart';
import 'motion.dart';
import 'progress_button.dart';
import 'progress_styles.dart';
import 'tier_badge.dart';

/// Tier, XP bar, stars and levels cleared, with an optional "continue" button.
class PlayerProgressCard extends StatelessWidget {
  const PlayerProgressCard({
    super.key,
    required this.xp,
    this.stars = 0,
    this.maxStars = 0,
    this.completedLevels = 0,
    this.totalLevels = 0,
    this.continueLabel,
    this.onContinue,
  });

  final int xp;
  final int stars;
  final int maxStars;
  final int completedLevels;
  final int totalLevels;
  final String? continueLabel;
  final VoidCallback? onContinue;

  @override
  Widget build(BuildContext context) {
    final tier = PlayerTier.progressFor(xp);
    final next = tier.next;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: floatingCard(radius: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const TierBadge(),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'CURRENT TIER',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: khmerText(
                        11,
                        weight: FontWeight.w800,
                        color: AppTheme.textSecondary,
                        letterSpacing: 1.1,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      tier.tier.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: khmerText(20, weight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              _XpPill(xp: tier.xp),
            ],
          ),
          const SizedBox(height: 16),
          AnimatedBar(
            value: tier.fraction,
            color: AppTheme.primary,
            trackColor: AppTheme.primaryLight,
            height: 10,
          ),
          const SizedBox(height: 8),
          Text(
            next == null
                ? 'Top tier reached'
                : '${formatNumber(tier.xpToNext)} XP to ${next.name}',
            style: khmerText(12.5, color: AppTheme.textSecondary),
          ),
          if (totalLevels > 0) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _MiniProgress(
                    icon: Icons.star_rounded,
                    color: const Color(0xFFFFB020),
                    label: 'Stars',
                    value: stars,
                    max: maxStars,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _MiniProgress(
                    icon: Icons.check_circle_rounded,
                    color: AppTheme.success,
                    label: 'Levels cleared',
                    value: completedLevels,
                    max: totalLevels,
                  ),
                ),
              ],
            ),
          ],
          if (onContinue != null) ...[
            const SizedBox(height: 18),
            ProgressButton(
              label: continueLabel ?? 'Continue',
              icon: Icons.play_arrow_rounded,
              onPressed: onContinue,
            ),
          ],
        ],
      ),
    );
  }
}

/// Shown instead of [PlayerProgressCard] when nobody is signed in.
class GuestProgressCard extends StatelessWidget {
  const GuestProgressCard({super.key, required this.onSignIn});

  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: floatingCard(radius: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const TierBadge(size: 46),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Track your progress',
                  style: khmerText(18, weight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Sign in to save your scores, earn XP and stars, and climb the leaderboard.',
            style: khmerText(14, color: AppTheme.textSecondary, height: 1.4),
          ),
          const SizedBox(height: 16),
          ProgressButton(label: 'Sign in', onPressed: onSignIn),
        ],
      ),
    );
  }
}

/// The player's XP, counting up, in a soft primary pill.
class _XpPill extends StatelessWidget {
  const _XpPill({required this.xp});

  final int xp;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: AppTheme.primaryLight,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.bolt_rounded, size: 16, color: AppTheme.primary),
          const SizedBox(width: 4),
          CountUpText(
            value: xp,
            suffix: ' XP',
            style: khmerText(
              13.5,
              weight: FontWeight.w800,
              color: AppTheme.primary,
            ),
          ),
        ],
      ),
    );
  }
}

/// A small tinted box: label, "value / max" and a thin bar.
class _MiniProgress extends StatelessWidget {
  const _MiniProgress({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
    required this.max,
  });

  final IconData icon;
  final Color color;
  final String label;
  final int value;
  final int max;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: khmerText(
                    12.5,
                    weight: FontWeight.w700,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '$value',
                  style: khmerText(20, weight: FontWeight.w800),
                ),
                TextSpan(
                  text: ' / $max',
                  style: khmerText(
                    13,
                    weight: FontWeight.w600,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
            maxLines: 1,
          ),
          const SizedBox(height: 8),
          AnimatedBar(
            value: max == 0 ? 0 : value / max,
            color: color,
            trackColor: color.withValues(alpha: 0.18),
            height: 6,
          ),
        ],
      ),
    );
  }
}
