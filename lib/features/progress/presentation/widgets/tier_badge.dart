import 'package:flutter/material.dart';

import 'progress_styles.dart';

/// The round gold medal shown next to a player's tier.
class TierBadge extends StatelessWidget {
  const TierBadge({super.key, this.size = 52});

  final double size;

  static const Color _gold = Color(0xFFF5A524);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFE08A), _gold],
        ),
        boxShadow: softShadow(color: _gold, opacity: 0.45, blur: 14, y: 4),
      ),
      child: Icon(
        Icons.workspace_premium_rounded,
        color: Colors.white,
        size: size * 0.54,
      ),
    );
  }
}
