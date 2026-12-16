import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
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
    this.suffix = '',
  });

  final IconData icon;
  final Color color;
  final int value;
  final String label;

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
