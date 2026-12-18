import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import 'progress_styles.dart';

/// An icon in a tinted circle followed by a short line of text, for lists of
/// tips and benefits.
class TipRow extends StatelessWidget {
  const TipRow({
    super.key,
    required this.icon,
    required this.color,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 17, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: khmerText(13.5, color: AppTheme.ink, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}
