import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/progress_models.dart';
import 'progress_styles.dart';
import 'star_rating.dart';

/// "★★☆  Best 820" shown under a level once it has been played.
class LevelProgressLine extends StatelessWidget {
  const LevelProgressLine({super.key, required this.progress});

  final LevelProgress progress;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        StarRating(stars: progress.bestStars, size: 18),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            'Best ${formatNumber(progress.bestScore)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: khmerText(
              12,
              weight: FontWeight.w600,
              color: AppTheme.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}
