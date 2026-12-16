import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../levels/domain/game_level.dart';
import '../../../progress/presentation/widgets/progress_styles.dart';

/// A section title with an optional action on the right ("See all").
class HomeSectionHeader extends StatelessWidget {
  const HomeSectionHeader({
    super.key,
    required this.title,
    this.action,
    this.onAction,
  });

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final label = action;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 8, 0),
      child: Row(
        children: [
          Expanded(
            child: Text(title, style: khmerText(18, weight: FontWeight.w800)),
          ),
          if (label != null)
            TextButton(
              onPressed: onAction,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: khmerText(
                      14,
                      weight: FontWeight.w700,
                      color: AppTheme.primary,
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: AppTheme.primary,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// One Khmer word from the dictionary, a different one each day.
class WordOfTheDayCard extends StatelessWidget {
  const WordOfTheDayCard({super.key, required this.word});

  final WordEntry word;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: floatingCard(radius: 22),
      child: Row(
        children: [
          Container(
            height: 76,
            constraints: const BoxConstraints(minWidth: 76, maxWidth: 124),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: brandGradient,
              borderRadius: BorderRadius.circular(18),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                word.word,
                style: khmerText(
                  30,
                  weight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.auto_awesome_rounded,
                      size: 14,
                      color: Color(0xFFF59E0B),
                    ),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        'WORD OF THE DAY',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: khmerText(
                          11,
                          weight: FontWeight.w800,
                          color: const Color(0xFFB7791F),
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                if (word.romanization.isNotEmpty)
                  Text(
                    word.romanization,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: khmerText(18, weight: FontWeight.w800),
                  ),
                if (word.meaningEn.isNotEmpty)
                  Text(
                    word.meaningEn,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: khmerText(14, color: AppTheme.textSecondary),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The player's place on the leaderboard, opening the Ranking tab.
class RankTeaserCard extends StatelessWidget {
  const RankTeaserCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(22);

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Ink(
          padding: const EdgeInsets.all(16),
          decoration: floatingCard(radius: 22),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFFFD66B), Color(0xFFF59E0B)],
                  ),
                  boxShadow: softShadow(
                    color: const Color(0xFFF59E0B),
                    opacity: 0.35,
                    blur: 12,
                    y: 4,
                  ),
                ),
                child: const Icon(
                  Icons.emoji_events_rounded,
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
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: khmerText(15.5, weight: FontWeight.w800),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: khmerText(13, color: AppTheme.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(
                  color: AppTheme.canvas,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.chevron_right_rounded,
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

/// Stands in for the level card while levels load, or when they could not.
class LevelsPlaceholderCard extends StatelessWidget {
  const LevelsPlaceholderCard({
    super.key,
    required this.isLoading,
    required this.onRetry,
  });

  final bool isLoading;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 150,
      padding: const EdgeInsets.all(20),
      decoration: floatingCard(radius: 26),
      alignment: Alignment.center,
      child: isLoading
          ? const CircularProgressIndicator()
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Could not load the levels',
                  style: khmerText(16, weight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  'Check your connection and try again.',
                  textAlign: TextAlign.center,
                  style: khmerText(13, color: AppTheme.textSecondary),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: onRetry,
                  child: Text(
                    'Try again',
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
