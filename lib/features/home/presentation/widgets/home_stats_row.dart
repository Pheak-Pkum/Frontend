import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../progress/presentation/widgets/stat_tile.dart';
import '../home_text.dart';

/// Games played, best score and stars, as three floating tiles.
class HomeStatsRow extends StatelessWidget {
  const HomeStatsRow({
    super.key,
    required this.gamesPlayed,
    required this.bestScore,
    required this.stars,
    required this.maxStars,
  });

  final int gamesPlayed;
  final int bestScore;
  final int stars;
  final int maxStars;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: StatTile(
            icon: Icons.sports_esports_rounded,
            color: AppTheme.primary,
            value: gamesPlayed,
            label: 'Games played',
            khmerLabel: HomeText.gamesPlayed,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: StatTile(
            icon: Icons.emoji_events_rounded,
            color: const Color(0xFFF59E0B),
            value: bestScore,
            label: 'Best score',
            khmerLabel: HomeText.bestScoreLabel,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: StatTile(
            icon: Icons.star_rounded,
            color: const Color(0xFFFFB020),
            value: stars,
            suffix: maxStars > 0 ? ' / $maxStars' : '',
            label: 'Stars',
            khmerLabel: HomeText.stars,
          ),
        ),
      ],
    );
  }
}
