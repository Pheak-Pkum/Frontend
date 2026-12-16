import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

/// 0-3 filled stars. Used on level cards and in the result dialog.
class StarRating extends StatelessWidget {
  const StarRating({
    super.key,
    required this.stars,
    this.maxStars = 3,
    this.size = 18,
    this.spacing = 2,
  });

  final int stars;
  final int maxStars;
  final double size;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$stars of $maxStars stars',
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < maxStars; i++) ...[
              if (i > 0) SizedBox(width: spacing),
              Icon(
                Icons.star_rounded,
                size: size,
                color: i < stars ? AppTheme.secondary : AppTheme.border,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
