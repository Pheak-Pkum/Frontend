import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/bilingual_text.dart';
import 'motion.dart';
import 'progress_styles.dart';

/// A small floating card: an icon in a tinted circle, a number that counts up,
/// and a label. Used in rows of three on Home and Profile.
class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
    this.khmerLabel,
    this.suffix = '',
  });

  final IconData icon;
  final Color color;
  final int value;
  final String label;

  /// [label] in Khmer, shown above it. Left out on screens without Khmer.
  final String? khmerLabel;

  /// Shown after the number, such as " / 18".
  final String suffix;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 14, 10, 14),
      decoration: floatingCard(radius: 20),
      child: Column(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.13),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 20, color: color),
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: CountUpText(
              value: value,
              suffix: suffix,
              style: khmerText(19, weight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: 2),
          if (khmerLabel != null)
            BilingualText(
              showEnglish: false,
              khmer: khmerLabel!,
              english: label,
              khmerSize: 12,
              englishSize: 11,
              khmerWeight: FontWeight.w700,
              color: AppTheme.textSecondary,
              alignment: CrossAxisAlignment.center,
              khmerMaxLines: 1,
              englishMaxLines: 1,
            )
          else
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: khmerText(12, color: AppTheme.textSecondary),
            ),
        ],
      ),
    );
  }
}
